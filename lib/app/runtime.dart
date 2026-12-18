import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../application/account_session.dart';
import '../application/call_coordinator.dart';
import '../application/update_gate.dart';
import '../application/voice_catalog.dart';
import '../data/call_history_repository.dart';
import '../data/character_repository.dart';
import '../data/hosted_character_repository.dart';
import '../data/local/call_store.dart';
import '../data/local/hosted_character_cache.dart';
import '../data/local/repositories.dart';
import '../data/services/vidu_api.dart';
import '../data/services/agora_rtc.dart';
import '../data/services/hosted_api.dart';
import '../data/services/hosted_call_gateway.dart';
import '../data/services/app_version.dart';
import '../data/services/official_catalog.dart';
import '../data/services/microphone_permission.dart';
import '../data/services/secure_login_store.dart';
import '../domain/hosted_character.dart';
import '../domain/hosted_ports.dart';
import '../domain/language.dart';
import '../domain/models.dart';
import '../domain/vidu_platform.dart';

class AppRuntime {
  AppRuntime(
    this.local,
    this.credentials,
    this.api,
    this.profileId, {
    CallCoordinator? callsOverride,
    CallHistoryRepository? historyOverride,
    ViduPlatform? platform,
    HostedApi? hosted,
    FlutterSecureStorage? sessionStorage,
    DateTime Function()? now,
    Future<String> Function()? currentVersion,
  }) : platform = platform ?? buildPlatform {
    characters = CharacterRepository(local, credentials, api);
    loginStore = SecureLoginStore(
      sessionStorage ?? const FlutterSecureStorage(),
    );
    this.hosted = hosted ?? HostedClient.open();
    account = AccountSession(
      api: this.hosted,
      store: loginStore,
      now: now ?? DateTime.now,
    );
    // The hosted call chain: every method carries its own token through the
    // session, and the control channel joins by the service's call id.
    gateway = HostedCallGateway(
      api: this.hosted,
      session: account,
      baseUrl: this.hosted.baseUrl,
    );
    calls =
        callsOverride ??
        CallCoordinator(
          gateway: gateway,
          store: DriftCallStore(local),
          rtcFactory: AgoraRtcSession.new,
          microphonePermission: MicrophonePermission.request,
          platform: this.platform,
        );
    history =
        historyOverride ??
        CallHistoryRepository(
          gateway: gateway,
          db: local.db,
          cache: HostedCharacterCache(local.db),
          accountId: () => account.accountId,
        );
    hostedCharacters = HostedCharacterRepository(
      api: this.hosted,
      session: account,
      cache: HostedCharacterCache(local.db),
      local: local,
    );
    update = UpdateGate(
      loadConfig: () => account.authorized(this.hosted.config),
      currentVersion: currentVersion ?? appVersionFromPlatform,
    );
  }
  final LocalRepository local;
  final CredentialRepository credentials;
  final ViduApi api;

  /// The login on the hosted service, and the only places that handle its tokens.
  late final LoginStore loginStore;
  late final HostedApi hosted;
  late final AccountSession account;

  /// The hosted call chain and the account's history over it.
  late final HostedCallGateway gateway;
  late final CallHistoryRepository history;

  /// What this build's version may do, against the config the service sends.
  late final UpdateGate update;
  final String profileId;
  final ViduPlatform platform;

  /// The characters of the login (CHAR-05): the service is the authority and
  /// the local cache keeps what it confirmed. This is what the pages read and
  /// write; the V1 [CharacterRepository] below remains only for rows an older
  /// version wrote.
  late final HostedCharacterRepository hostedCharacters;
  late final CharacterRepository characters;
  late final CallCoordinator calls;

  /// The app on its storage. [secure] and [openStorage] are the device's; tests hand
  /// in their own.
  static Future<AppRuntime> open({
    ViduPlatform? platform,
    FlutterSecureStorage? secure,
    Future<LocalRepository> Function()? openStorage,
  }) async {
    final local = await (openStorage ?? LocalRepository.open)();
    final credentials = CredentialRepository(local, secure: secure);
    // A key kept by the version this one grows out of stays where it is and is never
    // read: the service holds the key now (PRD D-05, D-12), and nothing here may
    // send one.
    final runtime = AppRuntime(
      local,
      credentials,
      ViduApi(platform: platform),
      await local.profileId(),
      platform: platform,
      sessionStorage: credentials.secure,
    );
    // Before the first frame, so that the first page is chosen with the kept login
    // in mind rather than changed a moment later.
    await runtime.account.restore();
    return runtime;
  }

  /// The language this device last showed the interface in.
  Future<LanguagePreference> storedLanguage() async =>
      LanguagePreference.fromStored(await local.setting('language'));

  /// Brings the local call rows level with the service at startup: every row
  /// the last run left unresolved is reconciled against the call it names, and
  /// a creation whose answer was lost is bound to the open call the account's
  /// history shows (GET /v1/calls) before it is reconciled. Rows a pre-hosted
  /// version wrote keep their Vidu ids and stay as recorded — the service holds
  /// the key now, and nothing here sends one.
  Future<void> reconcileKnownCalls() async {
    final store = DriftCallStore(local);
    final rows = await local.db.select(local.db.calls).get();
    for (final row in rows.where(
      (r) => !r.endConfirmed && r.phase != 'failed',
    )) {
      try {
        var serverCallId = row.serverCallId;
        if (serverCallId == null && row.liveId != null) {
          // A Vidu-era row: its live id names a platform session no hosted
          // call can answer for, and the key it needs is never read. Leave it
          // exactly as recorded.
          continue;
        }
        if (serverCallId == null) {
          // A lost creation: the account's history is the one place that knows
          // whether a call went out. Matching is by character, the only field
          // both sides recorded.
          serverCallId = await calls.findOpenCall(row.characterId);
          if (serverCallId == null) {
            // Nothing open on the service: either the answer was a refusal or
            // the call already ended. It reads as pending until the history
            // page meets its settled record.
            await store.update(row.id, {'phase': 'pending'});
            continue;
          }
          await store.update(row.id, {'serverCallId': serverCallId});
        }
        await calls.reconcile(row.id, serverCallId);
      } on Object {
        /* Kept pending. */
      }
    }
  }
}

final runtimeProvider = Provider<AppRuntime>(
  (ref) => throw UnimplementedError('Bootstrap required'),
);
// Composition boundary: tests replace the native screen flag, not call logic.
final screenAwakeProvider = Provider<Future<void> Function(bool)>((ref) {
  return (enabled) => WakelockPlus.toggle(enable: enabled);
});

/// The account the login currently acts for. It re-runs on every login change,
/// so consumers of it are rebuilt when the acting account changes — including
/// from nobody to somebody and back.
final hostedAccountIdProvider = StreamProvider<String?>((ref) async* {
  final runtime = ref.watch(runtimeProvider);
  yield runtime.account.accountId;
  yield* runtime.account.changes.map((_) => runtime.account.accountId);
});

/// The characters of the signed-in account, as the service last confirmed them
/// (CHAR-05). The stream follows the acting account: without a login there is
/// no account to read, and a login change re-opens the cache under the new id.
final charactersProvider = StreamProvider<List<HostedCharacter>>((ref) {
  ref.watch(hostedAccountIdProvider);
  return ref.watch(runtimeProvider).hostedCharacters.watch();
});
final officialCatalogProvider = FutureProvider((ref) {
  final catalog = OfficialCatalog(
    platform: ref.watch(runtimeProvider).platform,
  );
  ref.onDispose(catalog.dispose);
  return catalog.load();
});

/// Keeps what a signed-in account sees current: the service's character list
/// pulled into the cache (CHAR-05) and its voice catalog installed (VOICE-01).
/// It follows the login, not every token swap: a renewal acts for the same
/// account, so only a change of the acting account re-runs the pulls (a
/// renewal emits a login change too). A failure leaves what is already
/// installed in place — the pages never wait on this to show a character.
final hostedCatalogSyncProvider = Provider<VoiceCatalogService>((ref) {
  final runtime = ref.watch(runtimeProvider);
  final voices = VoiceCatalogService(
    api: runtime.hosted,
    session: runtime.account,
  );
  String? lastAccountId;
  void sync() {
    final accountId = runtime.account.accountId;
    final unchanged = accountId == lastAccountId;
    lastAccountId = accountId;
    if (accountId == null) {
      voices.reset();
      return;
    }
    if (unchanged) return;
    // A failed pull is retried by the next login change; what the cache
    // already holds keeps serving the pages either way.
    unawaited(
      runtime.hostedCharacters.list().catchError(
        (Object _) => <HostedCharacter>[],
      ),
    );
    unawaited(voices.refresh());
  }

  sync();
  final subscription = runtime.account.changes.listen((_) => sync());
  ref.onDispose(subscription.cancel);
  return voices;
});
final messagesProvider = StreamProvider.family(
  (ref, String callId) =>
      ref.watch(runtimeProvider).local.watchMessages(callId),
);
final callProvider = StreamProvider<CallSnapshot>((ref) async* {
  final coordinator = ref.watch(runtimeProvider).calls;
  yield coordinator.snapshot;
  yield* coordinator.changes;
});
