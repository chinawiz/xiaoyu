import 'dart:io';
import 'dart:async';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/application/call_coordinator.dart';
import 'package:xiaoyu/app/locale_controller.dart';
import 'package:xiaoyu/app/runtime.dart' as runtime;
import 'package:xiaoyu/data/local/database.dart';
import 'package:xiaoyu/data/local/hosted_character_cache.dart';
import 'package:xiaoyu/data/local/repositories.dart';
import 'package:xiaoyu/data/services/secure_login_store.dart';
import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/language.dart';
import 'package:xiaoyu/domain/models.dart' as domain;
import 'package:xiaoyu/domain/vidu_platform.dart';
import 'package:xiaoyu/presentation/adult_gate.dart';
import 'package:xiaoyu/presentation/clock.dart';
import 'package:xiaoyu/presentation/controllers.dart';
import 'package:xiaoyu/presentation/voice_preview.dart';
import 'package:xiaoyu/domain/voice_preview.dart';
import 'package:xiaoyu/ui/call_history.dart';
import 'package:xiaoyu/ui/core/design.dart';
import 'package:xiaoyu/l10n/generated/app_localizations.dart';

import 'fake_hosted_api.dart';
import 'offline.dart';

/// The history page's answer, as the fixture scripts it: the records stand in
/// for what the service's pages would carry.
class _ScriptedHistory extends HistoryController {
  _ScriptedHistory(this.view);
  final HistoryView view;
  @override
  Future<HistoryView> build() async => view;
}

/// The detail page's transcript, as the fixture scripts it: the lines stand in
/// for what the service's messages answer would carry.
class _ScriptedTranscript extends TranscriptController {
  _ScriptedTranscript(this.view) : super('');
  final TranscriptView view;
  @override
  Future<TranscriptView> build() async => view;
}

const companion = domain.Character(
  id: 'fixture-character',
  name: '小遇',
  persona: 'A kind companion.',
  avatarId: 'offline-asset',
  assetStatus: 'success',
  summary: 'A quiet moment, a familiar voice.',
  imagePath: 'companion.png',
);

/// The same companion as the hosted service holds it: the row the pages read
/// (CHAR-05). Saved into the cache and listed by the fake service, so edits
/// patch instead of create and the home pull keeps it.
const hostedCompanion = HostedCharacter(
  id: 'fixture-character',
  revision: 1,
  name: '小遇',
  prompt: 'A kind companion.',
  avatarId: 'offline-asset',
  assetStatus: AssetStatuses.success,
  summary: 'A quiet moment, a familiar voice.',
  imagePath: 'companion.png',
);

/// The official catalog the fake service delivers: two pre-built roles, the
/// second without a picture, exactly as the contract's list answer may carry.
const officialCompanionCatalog = OfficialCharacterCatalog(
  version: 'fake-official-1',
  items: [
    OfficialCharacterEntry(
      id: 'offline-role-1',
      name: '离线角色 A',
      description: '温柔耐心的朋友。',
      imageUrl: 'https://example.invalid/profile.png',
    ),
    OfficialCharacterEntry(id: 'offline-role-2', name: '离线角色 B'),
  ],
);

/// The account of the login a fixture starts with: the one the fake service reports.
const signedInAccount = Account(id: 'user-1', email: 'ada@example.com');

class Fixture {
  Fixture({
    this.locale = 'zh',
    this.phase = domain.CallPhase.idle,
    this.empty = false,
    this.longContent = false,
    this.state = 'data',
    this.callsOverride,
    this.screenAwake,
    this.currentVersion,
    this.historyCount = 1,
    this.previewAudio,
    this.platform,
    this.hosted,
    this.secure,
    this.language,
    this.now,
    this.signedIn = true,
    this.adultConfirmed = true,
    this.account = signedInAccount,
    this.callEvents,
  });
  final DateTime Function()? now;
  final HostedApi? hosted;
  final FlutterSecureStorage? secure;

  /// The account of that login, as the service last described it.
  final Account account;

  /// What the app is told about the call, instead of the coordinator. Nothing drives
  /// a real call in a test.
  final Stream<domain.CallSnapshot>? callEvents;

  /// Whether the device starts with a login kept in secure storage, as it does for
  /// everybody who has signed in before. Pages behind the login need it.
  final bool signedIn;

  /// The language this device was last set to. `locale` when not given.
  final LanguagePreference? language;

  /// Whether this device has the adult confirmation (SAFE-04) on record. Every
  /// ordinary run starts on a device that has confirmed long ago; the gate
  /// tests hand in `false`.
  final bool adultConfirmed;
  final CallCoordinator? callsOverride;
  final PreviewAudio? previewAudio;
  final ViduPlatform? platform;
  final Future<void> Function(bool)? screenAwake;

  /// The version the build under test reports of itself, instead of asking the
  /// platform. Left alone, the platform is not there and the version gate
  /// judges nobody.
  final Future<String> Function()? currentVersion;
  final String locale;
  final int historyCount;
  final String state;
  final domain.CallPhase phase;
  final bool empty, longContent;
  late AppDatabase db;
  late Directory dir;
  late runtime.AppRuntime app;
  late ProviderContainer container;
  Future<void> open() async {
    dir = Directory.systemTemp.createTempSync('xiaoyu-fixture-');
    File('test/assets/companion.png').copySync('${dir.path}/companion.png');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final local = LocalRepository(db, dir);
    final secure = this.secure ?? MemorySecure();
    final hosted = this.hosted ?? FakeHostedApi();
    if (signedIn) {
      await SecureLoginStore(secure).save(
        HostedTokens(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          sessionId: 'session-1',
          // Good for the next few minutes of the real clock the pages read.
          expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 14)),
          account: account,
        ),
      );
    }
    app = runtime.AppRuntime(
      local,
      callsOverride: callsOverride,
      platform: platform,
      hosted: hosted,
      sessionStorage: secure,
      now: now,
      currentVersion: currentVersion,
    );
    // Before the first frame, as the app does, so the first page is chosen with the
    // kept login in mind.
    await app.account.restore();
    if (!empty && signedIn) {
      // The companion lives on the hosted side: listed by the fake service and
      // kept in the account's cache, exactly as a confirmed save would leave it.
      final fake = hosted as FakeHostedApi;
      fake.charactersById[hostedCompanion.id] = hostedCompanion;
      await HostedCharacterCache(db).save(
        account.id,
        longContent
            ? hostedCompanion.copyWith(name: '这是一个很长的角色名字 Long Companion')
            : hostedCompanion,
      );
    }
    app.calls.snapshot = domain.CallSnapshot(
      phase: phase,
      character: companion,
      callId: phase == domain.CallPhase.idle ? null : 'offline-call',
      controlReady: phase == domain.CallPhase.connected,
    );
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        if (previewAudio != null)
          previewAudioFactoryProvider.overrideWithValue(() => previewAudio!),
        voiceAvatarProvider.overrideWithValue(
          (_) =>
              MemoryImage(File('test/assets/companion.png').readAsBytesSync()),
        ),
        runtime.runtimeProvider.overrideWithValue(app),
        if (callEvents != null)
          runtime.callProvider.overrideWith((_) => callEvents!),
        storedLanguageProvider.overrideWithValue(
          language ?? LanguagePreference.values.byName(locale),
        ),
        storedAdultConfirmationProvider.overrideWithValue(adultConfirmed),
        clockProvider.overrideWithValue(now ?? DateTime.now),
        runtime.screenAwakeProvider.overrideWithValue(
          screenAwake ?? (_) async {},
        ),
        runtime.officialCatalogProvider.overrideWith(
          (ref) async => empty
              ? const OfficialCharacterCatalog(
                  version: 'fake-official-1',
                  items: [],
                )
              : officialCompanionCatalog,
        ),
        presenceAnimationProvider.overrideWithValue(false),
        // The data state reads the real hosted flow: the account's cache as the
        // repository watches it. Only the synthetic states stand in for it.
        if (state == 'loading' || state == 'error')
          runtime.charactersProvider.overrideWith(
            (ref) => state == 'loading'
                ? const Stream<List<HostedCharacter>>.empty()
                : Stream.error(const domain.AppFailure('storage')),
          ),
        if (state != 'loading' && state != 'error')
          historyControllerProvider.overrideWith(
            () => _ScriptedHistory(
              HistoryView(
                records: empty
                    ? const []
                    : [
                        for (var index = 0; index < historyCount; index++)
                          CallRecord(
                            id: index == 0
                                ? 'offline-history'
                                : 'offline-history-$index',
                            character: companion,
                            phase: 'ended',
                            createdAt: DateTime.utc(
                              2026,
                              1,
                              1,
                              12,
                            ).subtract(Duration(hours: index)),
                            endConfirmed: true,
                            ownerId: 'offline-account',
                            serverCallId: index == 0
                                ? 'srv-offline-history'
                                : 'srv-offline-history-$index',
                            serverStatus: 'settled',
                            billedSeconds: 12,
                            deductedSeconds: 12,
                            uncoveredSeconds: 0,
                          ),
                      ],
                canLoadOlder: false,
              ),
            ),
          ),
        transcriptProvider.overrideWith2(
          (id) => _ScriptedTranscript(
            TranscriptView(
              lines: empty
                  ? const []
                  : [
                      ChatMessage(
                        'assistant',
                        longContent
                            ? List.filled(
                                15,
                                'A long conversation 很长的一段对话。',
                              ).join()
                            : '很高兴遇见你。',
                        'observed',
                      ),
                    ],
              fromCache: false,
            ),
          ),
        ),
      ],
    );
  }

  Widget widget({Widget? page}) {
    LiquidGlassEngine.liteGlassOnSkia = true;
    return UncontrolledProviderScope(
      container: container,
      child: page == null
          ? const XiaoyuApp()
          : MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: XiaoyuDesign.theme,
              home: page,
            ),
    );
  }

  Future<void> pump(
    WidgetTester tester, {
    String route = '/',
    Widget? page,
  }) async {
    tester.platformDispatcher.localesTestValue = [Locale(locale)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(widget(page: page));
    await tester.runAsync(
      () => precacheImage(
        FileImage(File('${dir.path}/companion.png')),
        tester.element(find.byType(MaterialApp)),
      ),
    );
    if (page == null && route != '/') {
      unawaited(container.read(routerProvider).push(route));
    }
    await tester.pump();
    // Complete the SDK's platform transition without waiting for indefinite
    // loading spinners to settle.
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> close() async {
    await FileImage(File('${dir.path}/companion.png')).evict();
    container.dispose();
    await app.calls.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  }
}
