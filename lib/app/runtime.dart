import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../application/account_session.dart';
import '../application/call_coordinator.dart';
import '../application/update_gate.dart';
import '../data/character_repository.dart';
import '../data/local/call_store.dart';
import '../data/local/repositories.dart';
import '../data/services/vidu_api.dart';
import '../data/services/vidu_signaling.dart';
import '../data/services/agora_rtc.dart';
import '../data/services/hosted_api.dart';
import '../data/services/app_version.dart';
import '../data/services/official_catalog.dart';
import '../data/services/microphone_permission.dart';
import '../data/services/secure_login_store.dart';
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
    ViduPlatform? platform,
    HostedApi? hosted,
    FlutterSecureStorage? sessionStorage,
    DateTime Function()? now,
    Future<String> Function()? currentVersion,
  }) : platform = platform ?? buildPlatform {
    characters = CharacterRepository(local, credentials, api);
    calls =
        callsOverride ??
        CallCoordinator(
          api: api,
          store: DriftCallStore(local),
          signalFactory: (credential, liveId) =>
              ViduSignaling(credential, liveId, platform: this.platform),
          rtcFactory: AgoraRtcSession.new,
          microphonePermission: MicrophonePermission.request,
          platform: this.platform,
        );
    loginStore = SecureLoginStore(
      sessionStorage ?? const FlutterSecureStorage(),
    );
    this.hosted = hosted ?? HostedClient.open();
    account = AccountSession(
      api: this.hosted,
      store: loginStore,
      now: now ?? DateTime.now,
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

  /// What this build's version may do, against the config the service sends.
  late final UpdateGate update;
  final String profileId;
  final ViduPlatform platform;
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

  Future<void> reconcileKnownCalls() async {
    final rows = await local.db.select(local.db.calls).get();
    for (final row in rows.where(
      (r) => !r.endConfirmed && r.phase != 'failed',
    )) {
      if (row.liveId == null) {
        await DriftCallStore(local).update(row.id, {'phase': 'pending'});
        continue;
      }
      // Only with the key the app holds, which in this version is none: one kept by
      // an older version is never read, and its calls stay as recorded.
      final credential = credentials.current;
      if (credential == null || credential.id != row.credentialId) continue;
      try {
        await calls.reconcile(row.id, row.liveId!, credential);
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
final charactersProvider = StreamProvider(
  (ref) => ref.watch(runtimeProvider).local.watchCharacters(),
);
final historyProvider = StreamProvider(
  (ref) => ref.watch(runtimeProvider).local.watchCalls(),
);
final officialCatalogProvider = FutureProvider((ref) {
  final catalog = OfficialCatalog(
    platform: ref.watch(runtimeProvider).platform,
  );
  ref.onDispose(catalog.dispose);
  return catalog.load();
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
