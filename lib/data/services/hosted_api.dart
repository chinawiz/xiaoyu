import 'package:dio/dio.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:wenyan_api/wenyan_api.dart' as api;

import '../../domain/hosted_account.dart';
import '../../domain/hosted_character.dart';
import '../../domain/hosted_ports.dart';
import '../../domain/voice_catalog.dart' show VoiceCatalogSnapshot;
import '../../domain/models.dart';

/// Talks to the hosted service through the client generated from its API contract
/// (`contracts/openapi.yaml`). The paths, the bodies and the answers all come from
/// there. This file only carries the results across to the app's own types, and turns
/// what the service sends into the app's failures.
class HostedClient implements HostedApi {
  /// A client for the service the build was pointed at. The address is given at build
  /// time; a build without one has a client that says so on every call.
  factory HostedClient.open({String? baseUrl}) => HostedClient(
    baseUrl: baseUrl ?? const String.fromEnvironment('WENYAN_API_BASE_URL'),
    now: DateTime.now,
  );

  /// [connect] opens a connection to the service. The client keeps one for the calls
  /// that carry no login and one for the access token in use; a test passes its own to
  /// see what goes over them.
  HostedClient({
    required this.baseUrl,
    required this._now,
    this._connect = _openConnection,
  });

  final String baseUrl;
  final DateTime Function() _now;
  final Dio Function() _connect;

  /// The connection for calls that carry no login.
  api.CustomServer? _anonymous;

  /// The connection that carries [_token], and that token.
  api.CustomServer? _signedIn;
  String? _token;

  @override
  Future<void> requestCode(String email) async {
    _requireAddress();
    await _read(
      api.AuthApi(_withoutLogin)
          .requestCode(body: api.CodeRequest(email: email)),
      (answer, status) => switch (answer) {
        api.RequestCodeResponse202() => null,
        api.RequestCodeResponse400(:final body) ||
        api.RequestCodeResponse415(:final body) ||
        api.RequestCodeResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<HostedTokens> signIn(
    String email,
    String code, {
    String deviceName = '',
  }) async {
    _requireAddress();
    return _read(
      api.AuthApi(_withoutLogin).exchangeCode(
        body: api.TokenRequest(
          email: email,
          code: code,
          deviceName: deviceName,
        ),
      ),
      (answer, status) => switch (answer) {
        api.ExchangeCodeResponse200(body: final tokens) => _login(tokens),
        api.ExchangeCodeResponse400(:final body) ||
        api.ExchangeCodeResponse401(:final body) ||
        api.ExchangeCodeResponse415(:final body) ||
        api.ExchangeCodeResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<HostedTokens> refresh(String refreshToken) async {
    _requireAddress();
    return _read(
      api.AuthApi(_withoutLogin)
          .refreshTokens(body: api.RefreshRequest(refreshToken: refreshToken)),
      (answer, status) => switch (answer) {
        api.RefreshTokensResponse200(body: final tokens) => _login(tokens),
        api.RefreshTokensResponse400(:final body) ||
        api.RefreshTokensResponse401(:final body) ||
        api.RefreshTokensResponse415(:final body) ||
        api.RefreshTokensResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<void> signOut(String sessionId, String accessToken) async {
    _requireAddress();
    await _read(
      api.AccountApi(_carrying(accessToken)).signOut(id: sessionId),
      (answer, status) => switch (answer) {
        api.SignOutResponse204() => null,
        api.SignOutResponse401(:final body) ||
        api.SignOutResponse404(:final body) ||
        api.SignOutResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<Account> account(String accessToken) async {
    _requireAddress();
    return _read(
      api.AccountApi(_carrying(accessToken)).getAccount(),
      (answer, status) => switch (answer) {
        api.GetAccountResponse200(body: final account) => _accountOf(account),
        api.GetAccountResponse401(:final body) ||
        api.GetAccountResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<AppConfig> config(String accessToken) async {
    _requireAddress();
    return _read(
      api.AccountApi(_carrying(accessToken)).getConfig(),
      (answer, status) => switch (answer) {
        api.GetConfigResponse200(body: final config) => _configOf(config),
        api.GetConfigResponse401(:final body) ||
        api.GetConfigResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<Quota> quota(String accessToken) async {
    _requireAddress();
    return _read(
      api.AccountApi(_carrying(accessToken)).getQuota(),
      (answer, status) => switch (answer) {
        api.GetQuotaResponse200(body: final quota) => Quota(
          availableSeconds: quota.availableSeconds,
          frozenSeconds: quota.frozenSeconds,
        ),
        api.GetQuotaResponse401(:final body) ||
        api.GetQuotaResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  // The characters-and-assets calls have no contract yet: the endpoints are
  // under review in docs/BACKEND_CONTRACT_PROPOSAL.md §2, and contracts/ is the
  // service repository's to extend. Nothing here may pretend an answer for a
  // call the contract has not promised, so each of them refuses loudly until
  // the reviewed contract lands and the generated client carries it (契约落地后
  // 复核：那时逐一换成对生成客户端的读取).
  Never _contractPending() => throw const AppFailure('contractPending');

  @override
  Future<List<HostedCharacter>> characters(String accessToken) =>
      _contractPending();

  @override
  Future<HostedCharacter> createCharacter(
    String accessToken,
    CharacterDraft draft,
  ) => _contractPending();

  @override
  Future<HostedCharacter> character(String accessToken, String id) =>
      _contractPending();

  @override
  Future<HostedCharacter> updateCharacter(
    String accessToken,
    String id,
    CharacterPatch patch,
  ) => _contractPending();

  @override
  Future<void> deleteCharacter(String accessToken, String id) =>
      _contractPending();

  @override
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  }) => _contractPending();

  @override
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId) =>
      _contractPending();

  @override
  Future<AvatarStatusReport> avatarStatus(
    String accessToken,
    String avatarId,
  ) => _contractPending();

  @override
  Future<OfficialCharacterCatalog> officialCharacters(String accessToken) =>
      _contractPending();

  @override
  Future<VoiceCatalogSnapshot> voices(String accessToken) => _contractPending();

  void _requireAddress() {
    // Without an address there is nothing to reach; saying "network" would send whoever
    // reads the error looking in the wrong place.
    if (baseUrl.isEmpty) throw const AppFailure('serviceNotConfigured');
  }

  api.CustomServer get _withoutLogin => _anonymous ??= _server(_connect());

  /// The connection that carries [accessToken]: opened the first time the token is
  /// used, kept while it is the one in use, and closed when another token takes over.
  api.CustomServer _carrying(String accessToken) {
    final kept = _signedIn;
    if (kept != null && _token == accessToken) return kept;
    kept?.dio.close();
    _token = accessToken;
    return _signedIn = _server(
      _connect()..interceptors.add(_Bearer(accessToken)),
    );
  }

  api.CustomServer _server(Dio dio) => api.CustomServer(
    baseUrl: baseUrl,
    serverConfig: ServerConfig<Dio>.client(dio),
  );

  /// Reads the result of a call: what the service answered, or the failure behind an
  /// answer that is not one of its own.
  Future<T> _read<R, T>(
    Future<TonikResult<R, Response<Object?>>> call,
    T Function(R answer, int status) read,
  ) async {
    final result = await call;
    return switch (result) {
      TonikSuccess(:final value, :final response) => read(
        value,
        response.statusCode ?? 0,
      ),
      TonikError(:final error, :final type) => throw _unanswered(type, error),
    };
  }

  /// A login as the service just handed it out. The service says how long the access
  /// token lasts from the moment it answered.
  HostedTokens _login(api.Tokens tokens) => HostedTokens.received(
    accessToken: tokens.accessToken,
    refreshToken: tokens.refreshToken,
    sessionId: tokens.sessionId,
    expiresIn: tokens.expiresIn,
    account: _accountOf(tokens.user),
    at: _now(),
  );
}

/// Throws the failure behind a refusal the service sent. It is reported by the name the
/// service gives it. A name this build has never heard of is `unknown`, which keeps it
/// apart from an answer that cannot be read.
Never _refusalOf(api.Error body, int status) => throw AppFailure(
  body.error == api.ErrorErrorModel.unknown ? 'unknown' : body.error.toJson(),
  status: status,
);

/// The failure behind an answer that is not one of the service's. `network` when
/// nothing came back that the contract knows about: the service could not be reached,
/// or what answered was not it, a proxy's error page for instance. `protocol` when the
/// service answered, but not in the shape it promised.
AppFailure _unanswered(TonikErrorType type, Object error) {
  if (type == TonikErrorType.network || error is ResponseDecodingException) {
    return const AppFailure('network');
  }
  // The remaining kinds cannot happen with this contract: its requests always encode,
  // and nothing here cancels a call. Should one occur all the same, it is read as an
  // answer that cannot be used, rather than left to surface as a crash.
  return const AppFailure('protocol');
}

Account _accountOf(api.Account account) =>
    Account(id: account.id, email: account.email, nickname: account.nickname);

AppConfig _configOf(api.AppConfig config) {
  final posted = config.announcement?.announcement;
  return AppConfig(
    minVersion: config.app.minVersion,
    forceUpdateVersion: config.app.forceUpdateVersion,
    purchaseEnabled: config.features.purchase,
    textChat: config.features.textChat,
    voiceSwitchInCall: config.features.voiceSwitchInCall,
    maxCallSeconds: config.calls.maxSeconds,
    minBalanceSeconds: config.calls.minBalanceSeconds,
    maxCharacters: config.maxCharacters,
    announcementTitle: posted?.title,
    announcementBody: posted?.body,
  );
}

/// Puts the access token on every request of the connection it belongs to.
class _Bearer extends Interceptor {
  _Bearer(this._token);

  final String _token;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Authorization'] = 'Bearer $_token';
    handler.next(options);
  }
}

Dio _openConnection() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    followRedirects: false,
  ),
);
