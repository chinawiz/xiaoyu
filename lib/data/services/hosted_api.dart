import 'package:dio/dio.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:wenyan_api/wenyan_api.dart' as api;

import '../../domain/hosted_account.dart';
import '../../domain/hosted_call.dart';
import '../../domain/hosted_character.dart';
import '../../domain/hosted_ports.dart';
import '../../domain/voice_catalog.dart'
    show VoiceCatalogSnapshot, VoiceOption, VoiceProvider;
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

  @override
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

  // The account half the pages edit: the profile, the way out, and the quota
  // ledger, over the generated client from the reviewed contract
  // (contracts/openapi.yaml, 账号 group).

  @override
  Future<Account> updateAccount(String accessToken, {String? nickname}) async {
    _requireAddress();
    return _read(
      api.AccountApi(_carrying(accessToken)).updateAccount(
        // An empty nickname clears it, as the contract reads `null` and `''`
        // alike; the service trims what it keeps.
        body: api.AccountUpdate(
          nickname: switch (nickname) {
            null || '' => null,
            final word => word,
          },
        ),
      ),
      (answer, status) => switch (answer) {
        api.UpdateAccountResponse200(body: final account) => _accountOf(
          account,
        ),
        api.UpdateAccountResponse400(:final body) ||
        api.UpdateAccountResponse401(:final body) ||
        api.UpdateAccountResponse415(:final body) ||
        api.UpdateAccountResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<void> deleteAccount(String accessToken) async {
    _requireAddress();
    await _read(
      api.AccountApi(_carrying(accessToken)).deleteAccount(),
      (answer, status) => switch (answer) {
        api.DeleteAccountResponse204() => null,
        api.DeleteAccountResponse401(:final body) ||
        api.DeleteAccountResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<QuotaEntryPage> quotaEntries(
    String accessToken, {
    String? before,
    int limit = 20,
  }) async {
    _requireAddress();
    return _read(
      api.AccountApi(_carrying(accessToken))
          .getQuotaEntries(limit: limit, before: before),
      (answer, status) => switch (answer) {
        api.GetQuotaEntriesResponse200(:final body) => QuotaEntryPage(
          entries: body.entries.map(_quotaEntryOf).toList(),
          nextCursor: body.nextCursor,
        ),
        api.GetQuotaEntriesResponse401(:final body) ||
        api.GetQuotaEntriesResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  // The characters-and-assets calls, over the generated client from the
  // reviewed contract (contracts/openapi.yaml, 角色 group). Each one sends what
  // the contract's request body spells and reads the answer through the domain
  // types; a refusal the service names comes back by that name.

  @override
  Future<List<HostedCharacter>> characters(String accessToken) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).listCharacters(),
      (answer, status) => switch (answer) {
        api.ListCharactersResponse200(:final body) =>
          body.characters.map(_characterOf).toList(),
        api.ListCharactersResponse401(:final body) ||
        api.ListCharactersResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<HostedCharacter> createCharacter(
    String accessToken,
    CharacterDraft draft,
  ) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).createCharacter(
        // The app keeps an unset optional field as ''; the contract's create
        // body carries only what is set, so an empty field is left out rather
        // than sent as an empty word.
        body: api.CharacterWrite(
          name: draft.name,
          summary: _optional(draft.summary),
          prompt: draft.prompt,
          openingPrompt: _optional(draft.openingPrompt),
          actionStyle: _optional(draft.actionStyle),
          voice: api.VoiceSelection(
            provider: _providerApiOf(draft.voice.provider),
            voiceId: draft.voice.id,
          ),
          avatarId: _optional(draft.avatarId),
          officialCharacterId: _optional(draft.officialCharacterId),
        ),
      ),
      (answer, status) => switch (answer) {
        api.CreateCharacterResponse200(:final body) => _characterOf(body),
        api.CreateCharacterResponse400(:final body) ||
        api.CreateCharacterResponse401(:final body) ||
        api.CreateCharacterResponse404(:final body) ||
        api.CreateCharacterResponse415(:final body) ||
        api.CreateCharacterResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<HostedCharacter> character(String accessToken, String id) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).getCharacter(id: id),
      (answer, status) => switch (answer) {
        api.GetCharacterResponse200(:final body) => _characterOf(body),
        api.GetCharacterResponse401(:final body) ||
        api.GetCharacterResponse404(:final body) ||
        api.GetCharacterResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<HostedCharacter> updateCharacter(
    String accessToken,
    String id,
    CharacterPatch patch,
  ) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).editCharacter(
        id: id,
        // Sparse, as the contract's edit receives it: a field left `null` here
        // is left out of the body and the service keeps its own. The patch's
        // `officialCharacterId` has no counterpart — the official source is
        // fixed at creation — so it is never sent.
        body: api.CharacterEdit(
          name: patch.name,
          summary: patch.summary,
          prompt: patch.prompt,
          openingPrompt: patch.openingPrompt,
          actionStyle: patch.actionStyle,
          voice: patch.voice == null
              ? null
              : api.VoiceSelection(
                  provider: _providerApiOf(patch.voice!.provider),
                  voiceId: patch.voice!.id,
                ),
          avatarId: patch.avatarId,
        ),
      ),
      (answer, status) => switch (answer) {
        api.EditCharacterResponse200(:final body) => _characterOf(body),
        api.EditCharacterResponse400(:final body) ||
        api.EditCharacterResponse401(:final body) ||
        api.EditCharacterResponse404(:final body) ||
        api.EditCharacterResponse415(:final body) ||
        api.EditCharacterResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<void> deleteCharacter(String accessToken, String id) async {
    _requireAddress();
    await _read(
      api.CharacterApi(_carrying(accessToken)).deleteCharacter(id: id),
      (answer, status) => switch (answer) {
        api.DeleteCharacterResponse204() => null,
        api.DeleteCharacterResponse401(:final body) ||
        api.DeleteCharacterResponse404(:final body) ||
        api.DeleteCharacterResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  }) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken))
          .uploadImage(body: _imageBody(name, bytes)),
      (answer, status) => switch (answer) {
        api.UploadImageResponse200(:final body) => body.id,
        api.UploadImageResponse400(:final body) ||
        api.UploadImageResponse401(:final body) ||
        api.UploadImageResponse413(:final body) ||
        api.UploadImageResponse415(:final body) ||
        api.UploadImageResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken))
          .createAvatar(body: api.AvatarCreate(imageId: imageId)),
      (answer, status) => switch (answer) {
        api.CreateAvatarResponse200(:final body) => CreatedAvatar(
          avatarId: body.avatarId,
          status: _statusWord(body.status),
        ),
        api.CreateAvatarResponse400(:final body) ||
        api.CreateAvatarResponse401(:final body) ||
        api.CreateAvatarResponse415(:final body) ||
        api.CreateAvatarResponse500(:final body) ||
        api.CreateAvatarResponse503(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<AvatarStatusReport> avatarStatus(
    String accessToken,
    String avatarId,
  ) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).getAvatarStatus(id: avatarId),
      (answer, status) => switch (answer) {
        api.GetAvatarStatusResponse200(:final body) => AvatarStatusReport(
          avatarId: body.avatarId,
          status: _statusWord(body.status),
          failureReason: body.failureReason ?? '',
        ),
        api.GetAvatarStatusResponse401(:final body) ||
        api.GetAvatarStatusResponse404(:final body) ||
        api.GetAvatarStatusResponse500(:final body) ||
        api.GetAvatarStatusResponse503(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<OfficialCharacterCatalog> officialCharacters(
    String accessToken,
  ) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).listOfficialCharacters(),
      (answer, status) => switch (answer) {
        api.ListOfficialCharactersResponse200(:final body) =>
          OfficialCharacterCatalog(
            version: body.version,
            items: body.items
                .map(
                  (entry) => OfficialCharacterEntry(
                    id: entry.id,
                    name: entry.name,
                    description: entry.description,
                    imageUrl: entry.imageUrl,
                  ),
                )
                .toList(),
          ),
        api.ListOfficialCharactersResponse401(:final body) ||
        api.ListOfficialCharactersResponse500(
          :final body,
        ) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<VoiceCatalogSnapshot> voices(String accessToken) async {
    _requireAddress();
    return _read(
      api.CharacterApi(_carrying(accessToken)).listVoices(),
      (answer, status) => switch (answer) {
        api.ListVoicesResponse200(:final body) => VoiceCatalogSnapshot(
          version: body.version,
          voices: body.voices.map(_voiceOptionOf).toList(),
        ),
        api.ListVoicesResponse401(:final body) ||
        api.ListVoicesResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  // The calls half of the service, over the generated client from the reviewed
  // contract (contracts/openapi.yaml, 通话 group). Creating a call is billable:
  // whatever this method answers, the caller must never send it twice — the
  // idempotency key is theirs to keep and repeat.

  @override
  Future<CallOpening> createCall(
    String accessToken, {
    required String characterId,
    required String idempotencyKey,
  }) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken)).createCall(
        body: api.CallCreateRequest(
          characterId: characterId,
          idempotencyKey: idempotencyKey,
        ),
      ),
      (answer, status) => switch (answer) {
        api.CreateCallResponse201(:final body) => _openingOf(
          body,
          repeated: false,
        ),
        api.CreateCallResponse200(:final body) => _openingOf(
          body,
          repeated: true,
        ),
        api.CreateCallResponse400(:final body) ||
        api.CreateCallResponse401(:final body) ||
        api.CreateCallResponse404(:final body) ||
        api.CreateCallResponse409(:final body) ||
        api.CreateCallResponse429(:final body) ||
        api.CreateCallResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<CallStatus> callDetail(String accessToken, String callId) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken)).getCall(id: callId),
      (answer, status) => switch (answer) {
        api.GetCallResponse200(:final body) => _statusOf(body),
        api.GetCallResponse401(:final body) ||
        api.GetCallResponse404(:final body) ||
        api.GetCallResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<CallStatus> endCall(String accessToken, String callId) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken)).endCall(id: callId),
      (answer, status) => switch (answer) {
        api.EndCallResponse200(:final body) => _statusOf(body),
        api.EndCallResponse401(:final body) ||
        api.EndCallResponse404(:final body) ||
        api.EndCallResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<void> deleteCall(String accessToken, String callId) async {
    _requireAddress();
    await _read(
      api.CallApi(_carrying(accessToken)).deleteCall(id: callId),
      (answer, status) => switch (answer) {
        api.DeleteCallResponse204() => null,
        api.DeleteCallResponse401(:final body) ||
        api.DeleteCallResponse404(:final body) ||
        api.DeleteCallResponse409(:final body) ||
        api.DeleteCallResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<CallTicket> callTicket(String accessToken, String callId) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken)).newCallTicket(id: callId),
      (answer, status) => switch (answer) {
        api.NewCallTicketResponse200(:final body) => CallTicket(
          ticket: body.ticket,
          expiresAt: body.ticketExpiresAt,
        ),
        api.NewCallTicketResponse401(:final body) ||
        api.NewCallTicketResponse404(:final body) ||
        api.NewCallTicketResponse409(:final body) ||
        api.NewCallTicketResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<List<CallTranscript>> callMessages(
    String accessToken,
    String callId, {
    int? after,
    int? limit,
  }) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken))
          .listCallMessages(after: after, limit: limit, id: callId),
      (answer, status) => switch (answer) {
        api.ListCallMessagesResponse200(:final body) =>
          body.messages
              .map(
                (line) => CallTranscript(
                  seq: line.seq,
                  // A speaker the contract does not list is an answer this build
                  // cannot read.
                  speaker: switch (line.speaker.name) {
                    'user' || 'assistant' => line.speaker.name,
                    _ => throw const AppFailure('protocol'),
                  },
                  content: line.content,
                ),
              )
              .toList(),
        api.ListCallMessagesResponse401(:final body) ||
        api.ListCallMessagesResponse404(:final body) ||
        api.ListCallMessagesResponse500(
          :final body,
        ) => _refusalOf(body, status),
      },
    );
  }

  @override
  Future<CallHistoryPage> callHistory(
    String accessToken, {
    DateTime? before,
    int? limit,
  }) async {
    _requireAddress();
    return _read(
      api.CallApi(_carrying(accessToken))
          .listCalls(before: before, limit: limit),
      (answer, status) => switch (answer) {
        api.ListCallsResponse200(:final body) => CallHistoryPage(
          calls: body.calls.map(_statusOf).toList(),
          nextCursor: body.nextCursor,
        ),
        api.ListCallsResponse401(:final body) ||
        api.ListCallsResponse500(:final body) => _refusalOf(body, status),
      },
    );
  }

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

/// A quota movement as the service just sent it. A kind word the contract does
/// not list is an answer this build cannot read.
QuotaEntry _quotaEntryOf(api.QuotaEntry entry) => QuotaEntry(
  id: entry.id,
  deltaSeconds: entry.deltaSeconds,
  balanceAfterSeconds: entry.balanceAfterSeconds,
  kind: switch (entry.kind.name) {
    final word when QuotaEntryKinds.serverWords.contains(word) => word,
    _ => throw const AppFailure('protocol'),
  },
  callId: entry.callId,
  reason: entry.reason ?? '',
  createdAt: entry.createdAt,
);

/// A call as the creation answer carries it. The RTC join facts pass through as
/// the four contract strings (`user_id` keeps the platform's exact spelling —
/// the RTC engine joins with it verbatim); a status word the contract does not
/// list is an answer this build cannot read.
CallOpening _openingOf(api.Call call, {required bool repeated}) => CallOpening(
  callId: call.id,
  status: _callStatusWord(call.status),
  rtc: call.rtc == null
      ? const {}
      : {
          'app_id': call.rtc!.appId,
          'channel_id': call.rtc!.channelId,
          'user_id': call.rtc!.userId,
          'token': call.rtc!.token,
        },
  ticket: call.ticket,
  ticketExpiresAt: call.ticketExpiresAt,
  deadlineAt: call.deadlineAt,
  createdAt: call.createdAt,
  repeated: repeated,
);

/// A call's state and settlement, as the detail answer spells them.
CallStatus _statusOf(api.CallDetail detail) => CallStatus(
  callId: detail.id,
  characterId: detail.characterId,
  status: _callStatusWord(detail.status),
  createdAt: detail.createdAt,
  endReason: detail.endReason,
  viduEndReason: detail.viduEndReason,
  billedSeconds: detail.billedSeconds,
  deductedSeconds: detail.deductedSeconds,
  uncoveredSeconds: detail.uncoveredSeconds,
  deadlineAt: detail.deadlineAt,
);

/// The service's status word behind one of the generated call status enums. The
/// generator folds a word the contract does not list into `unknown`, which reads
/// here — as everywhere the vocabulary is read — as `protocol`.
String _callStatusWord(Enum status) {
  final word = status.name;
  if (!CallStatuses.serverWords.contains(word)) {
    throw const AppFailure('protocol');
  }
  return word;
}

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

/// An unset optional field on the app's side. The create body carries only what
/// is set, so an empty word is left out rather than sent.
String? _optional(String value) => value.isEmpty ? null : value;

/// The generated provider enum behind the app's own one. The app's two
/// providers are exactly the ones the contract lists, so this is total.
api.VoiceSelectionProviderModel _providerApiOf(VoiceProvider provider) =>
    switch (provider) {
      VoiceProvider.qwenOmni => api.VoiceSelectionProviderModel.qwenOmni,
      VoiceProvider.doubao => api.VoiceSelectionProviderModel.doubao,
    };

/// A catalog voice as the pages see it. A provider word the contract does not
/// list is an answer this build cannot read.
VoiceOption _voiceOptionOf(api.VoiceCatalogEntry voice) => VoiceOption(
  provider: switch (voice.provider) {
    api.VoiceCatalogEntryProviderModel.qwenOmni => VoiceProvider.qwenOmni,
    api.VoiceCatalogEntryProviderModel.doubao => VoiceProvider.doubao,
    _ => throw const AppFailure('protocol'),
  },
  id: voice.voiceId,
  name: voice.name,
  description: voice.description,
  languages: voice.languages,
  languageSummary: voice.languageSummary,
  trialUrl: voice.trialUrl,
);

/// A character as the service just sent it. The reading itself stays in the
/// domain's [HostedCharacter.fromWire] — the one place the service's character
/// shape is checked (empty ids, absent optionals, the status vocabulary).
HostedCharacter _characterOf(api.Character character) =>
    HostedCharacter.fromWire({
      'id': character.id,
      'revision': character.revision,
      'name': character.name,
      'summary': character.summary,
      'prompt': character.prompt,
      'opening_prompt': character.openingPrompt,
      'action_style': character.actionStyle,
      'voice': {
        'provider': switch (character.voice.provider) {
          api.VoiceSelectionProviderModel.qwenOmni => 'qwen_omni',
          api.VoiceSelectionProviderModel.doubao => 'doubao',
          api.VoiceSelectionProviderModel.unknown => throw const AppFailure(
            'protocol',
          ),
        },
        'voice_id': character.voice.voiceId,
      },
      'image_id': character.imageId,
      'avatar_id': character.avatarId,
      'avatar_status': _statusWord(character.avatarStatus),
      'official_character_id': character.officialCharacterId,
    });

/// The service's status word behind one of the generated status enums. The
/// generator names every variant after its wire word and folds a word the
/// contract does not list into `unknown`, which reads here — as everywhere the
/// status vocabulary is read — as `protocol`.
String _statusWord(Enum status) {
  final word = status.name;
  if (!AssetStatuses.serverWords.contains(word)) {
    throw const AppFailure('protocol');
  }
  return word;
}

/// The POST /v1/images body: the picture's raw bytes with the content type the
/// file header names. The service re-checks the header against the declared
/// type, so the leading bytes decide which of the three accepted formats this
/// is; bytes that name none of them cannot succeed and are refused before the
/// request leaves the device.
api.V1ImagesPostBodyRequestBody _imageBody(String name, List<int> bytes) {
  final file = TonikFileBytes(bytes, fileName: name);
  if (_hasMagic(bytes, 0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return api.V1ImagesPostBodyRequestBodyPng(file);
  }
  if (_hasMagic(bytes, 0, [0xFF, 0xD8, 0xFF])) {
    return api.V1ImagesPostBodyRequestBodyJpeg(file);
  }
  if (_hasMagic(bytes, 0, _ascii('RIFF')) &&
      _hasMagic(bytes, 8, _ascii('WEBP'))) {
    return api.V1ImagesPostBodyRequestBodyWebp(file);
  }
  throw const AppFailure('imageInvalid');
}

List<int> _ascii(String word) => word.codeUnits;

bool _hasMagic(List<int> bytes, int offset, List<int> magic) {
  if (bytes.length < offset + magic.length) return false;
  for (var i = 0; i < magic.length; i++) {
    if (bytes[offset + i] != magic[i]) return false;
  }
  return true;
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
