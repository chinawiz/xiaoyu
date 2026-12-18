import 'dart:async';

import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';

/// How long an address waits before the app asks for another code for it. The service
/// would not send a second one sooner.
const codeResendInterval = Duration(seconds: 60);

/// What the pages show about the login. It never contains a token.
class AccountState {
  const AccountState({this.account, this.pendingEmail, this.codeRequestedAt});
  final Account? account;

  /// The address a code was last asked for, while nobody is signed in.
  final String? pendingEmail;

  /// When that was, by the clock the session was given. A page counts down from it with
  /// the real clock instead of waiting for this object to change.
  final DateTime? codeRequestedAt;

  bool get signedIn => account != null;

  @override
  String toString() =>
      'AccountState(${account ?? 'signed out'}, waiting for a code for: $pendingEmail)';
}

/// The one login this device has, and the only place that handles its tokens.
class AccountSession implements HostedSession {
  // The names without the underscore are what callers write: `api:`, `store:`, `now:`.
  AccountSession({
    required this._api,
    required this._store,
    required this._now,
  });

  final HostedApi _api;
  final LoginStore _store;
  final DateTime Function() _now;
  final _changes = StreamController<AccountState>.broadcast(sync: true);
  final _codeAskedAt = <String, DateTime>{};
  AccountState _state = const AccountState();
  HostedTokens? _tokens;

  AccountState get state => _state;

  /// The account this login acts for, or `null` while signed out. Data layers
  /// partition their caches by it (PRD ID-03) without touching tokens.
  @override
  String? get accountId => _state.account?.id;

  /// Emits the current state and every change after it.
  Stream<AccountState> get changes => _changes.stream;

  /// Picks the login back up from the last run. The secure storage is read once, however
  /// many times this is asked, and every call that needs the login asks first.
  Future<void> restore() => _restored ??= _restore();
  Future<void>? _restored;

  Future<void> _restore() async {
    try {
      final tokens = await _store.load();
      if (tokens != null) _accept(tokens);
    } on AppFailure {
      // Kept in a form this version cannot read. No login beats one nothing can use.
      await _store.clear();
    }
  }

  /// Asks for a verification code. Asking again for the same address within a minute does
  /// not reach the service: it would not send a second one, and answers the same way
  /// whether it did or not.
  Future<void> requestCode(String input) async {
    final email = normalizeEmail(input);
    final askedAt = _codeAskedAt[email];
    if (askedAt != null && _now().difference(askedAt) < codeResendInterval) {
      return;
    }
    await _api.requestCode(email);
    final sentAt = _now();
    _codeAskedAt[email] = sentAt;
    _set(
      AccountState(
        account: _state.account,
        pendingEmail: email,
        codeRequestedAt: sentAt,
      ),
    );
  }

  /// When a code was last asked for `email` during this run, by the clock above. A page
  /// keeps that address's minute from it, whatever other addresses were asked after.
  /// `null` if none was, or if `email` cannot be one.
  DateTime? codeRequestedAt(String email) {
    final String tidy;
    try {
      tidy = normalizeEmail(email);
    } on AppFailure {
      return null;
    }
    return _codeAskedAt[tidy];
  }

  /// Signs up or signs in; the service makes no difference.
  Future<void> signIn(String input, String code) async {
    final email = normalizeEmail(input);
    final tokens = await _api.signIn(email, code);
    await _store.save(tokens);
    _accept(tokens);
  }

  void _accept(HostedTokens tokens) {
    _tokens = tokens;
    _set(AccountState(account: tokens.account));
  }

  /// Runs `call` with an access token the service will accept.
  /// Calls that need a token at the same time wait for one renewal: presenting a refresh
  /// token twice makes the service end the login. A token the service refuses is traded in
  /// once and the call tried once more. A refused renewal ends the login on this device and
  /// throws `unauthorized`, as does calling with nobody signed in.
  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async {
    await restore();
    var accessToken = await _usableToken();
    try {
      return await call(accessToken);
    } on AppFailure catch (failure) {
      if (failure.code != 'unauthorized') rethrow;
      return await call(await _usableToken(tradeIn: true));
    }
  }

  Future<String> _usableToken({bool tradeIn = false}) async {
    final tokens = _tokens;
    if (tokens == null) throw const AppFailure('unauthorized');
    if (!tradeIn && tokens.usableAt(_now())) return tokens.accessToken;
    return (await _renew(tokens)).accessToken;
  }

  /// The renewal under way, if any, so that calls needing one wait for it.
  Future<HostedTokens>? _renewing;

  Future<HostedTokens> _renew(HostedTokens current) =>
      _renewing ??= _tradeIn(current.refreshToken)
          .whenComplete(() => _renewing = null);

  Future<HostedTokens> _tradeIn(String refreshToken) async {
    try {
      final tokens = await _api.refresh(refreshToken);
      await _store.save(tokens);
      _accept(tokens);
      return tokens;
    } on AppFailure catch (failure) {
      // The service no longer knows this login: nothing here may keep acting for it.
      if (failure.code == 'refreshRejected' || failure.code == 'unauthorized') {
        await _end();
        throw const AppFailure('unauthorized');
      }
      rethrow;
    }
  }

  /// Ends the login on this device and tells the service. Not reaching the service does
  /// not keep the login here.
  Future<void> signOut() async {
    await restore();
    final tokens = _tokens;
    if (tokens == null) return;
    await _end();
    try {
      await _api.signOut(tokens.sessionId, tokens.accessToken);
    } on AppFailure {
      // Gone from this device either way.
    }
  }

  /// Saves the profile (PATCH /v1/me) and keeps the session's account as the
  /// service now has it, so every page reading the login sees the new name.
  /// The service trims and bounds the nickname itself; its refusal comes back
  /// by its own name (`invalidRequest` past forty characters).
  Future<Account> updateNickname(String nickname) async {
    final account = await authorized(
      (accessToken) => _api.updateAccount(accessToken, nickname: nickname),
    );
    _set(AccountState(account: account));
    return account;
  }

  /// Deletes the account on the service (DELETE /v1/me) and ends the login on
  /// this device. Unrecoverable: characters, images and conversation content
  /// are gone at once, the call ledger survives only redacted. The device's
  /// local mirrors of the deleted data are wiped by the caller afterwards
  /// (`AppRuntime.clearAccountData`) — a local wipe can never stand in for the
  /// service's own deletion.
  Future<void> deleteAccount() async {
    await restore();
    final tokens = _tokens;
    if (tokens == null) throw const AppFailure('unauthorized');
    await authorized(_api.deleteAccount);
    await _end();
  }

  Future<void> _end() async {
    _tokens = null;
    await _store.clear();
    _set(const AccountState());
  }

  void _set(AccountState state) {
    _state = state;
    // A renewal can finish after the owner has disposed of the session.
    if (!_changes.isClosed) _changes.add(state);
  }

  /// Stops notifying. The login itself stays in secure storage.
  void dispose() {
    _changes.close();
  }
}
