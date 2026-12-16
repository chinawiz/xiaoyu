import 'dart:async';

import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';

/// A hosted service that answers from a script and records what the app asked of it.
/// Tokens here are made up and only ever meet fakes.
class FakeHostedApi implements HostedApi {
  final codeRequests = <String>[];
  final signInCalls = <(String, String)>[];
  final refreshCalls = <String>[];
  final signOutCalls = <(String, String)>[];

  /// The access token presented by each call that needs one, in order.
  final authorizedCalls = <String>[];

  /// What `signIn` and `refresh` hand out.
  HostedTokens tokens = HostedTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    sessionId: 'session-1',
    expiresAt: DateTime.utc(2026, 1, 1, 12, 15),
    account: const Account(id: 'user-1', email: 'ada@example.com'),
  );

  /// What a call fails with, once set.
  Object? requestCodeFailure, signInFailure, refreshFailure, signOutFailure;

  /// What `quota` answers: the account's balance.
  Quota balance = const Quota(availableSeconds: 0, frozenSeconds: 0);

  /// What `config` answers: the service's settings, changeable between calls.
  final configCalls = <String>[];
  AppConfig configAnswer = const AppConfig(
    minVersion: '0.0.0',
    forceUpdateVersion: '0.0.0',
    purchaseEnabled: false,
    textChat: true,
    voiceSwitchInCall: true,
    maxCallSeconds: 3600,
    minBalanceSeconds: 60,
    maxCharacters: 5,
  );

  /// What calls that need a token answer in order, one each. Once empty they succeed.
  /// The config calls stand outside this queue; see [configFailure].
  final authorizedFailures = <Object>[];

  /// What `config` answers with when it fails, once set.
  Object? configFailure;

  /// While set, `refresh` waits for it before answering.
  Completer<HostedTokens>? refreshGate;

  /// While set, `quota` waits for it before answering.
  Completer<void>? quotaGate;

  @override
  Future<void> requestCode(String email) async {
    codeRequests.add(email);
    if (requestCodeFailure case final failure?) throw failure;
  }

  @override
  Future<HostedTokens> signIn(
    String email,
    String code, {
    String deviceName = '',
  }) async {
    signInCalls.add((email, code));
    if (signInFailure case final failure?) throw failure;
    return tokens;
  }

  @override
  Future<HostedTokens> refresh(String refreshToken) async {
    refreshCalls.add(refreshToken);
    if (refreshFailure case final failure?) throw failure;
    return await refreshGate?.future ?? tokens;
  }

  @override
  Future<void> signOut(String sessionId, String accessToken) async {
    signOutCalls.add((sessionId, accessToken));
    if (signOutFailure case final failure?) throw failure;
  }

  @override
  Future<Account> account(String accessToken) async {
    authorizedCalls.add(accessToken);
    if (authorizedFailures.isNotEmpty) throw authorizedFailures.removeAt(0);
    return tokens.account;
  }

  @override
  Future<AppConfig> config(String accessToken) async {
    configCalls.add(accessToken);
    authorizedCalls.add(accessToken);
    // The gate asks for the config as soon as a login is open, so a queued
    // answer meant for the quota an account page shows must not be spent on
    // it. What a config call fails with is its own to say.
    if (configFailure case final failure?) throw failure;
    return configAnswer;
  }

  @override
  Future<Quota> quota(String accessToken) async {
    authorizedCalls.add(accessToken);
    await quotaGate?.future;
    if (authorizedFailures.isNotEmpty) throw authorizedFailures.removeAt(0);
    return balance;
  }
}
