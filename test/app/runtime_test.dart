import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/app/runtime.dart';
import 'package:xiaoyu/data/local/call_store.dart';
import 'package:xiaoyu/data/local/database.dart';
import 'package:xiaoyu/data/services/vidu_api.dart';
import 'package:xiaoyu/data/local/repositories.dart';
import 'package:xiaoyu/data/services/vidu_signaling.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';

import '../support/fixture.dart';
import '../support/offline.dart';
import '../support/spy_calls.dart';

void main() {
  for (final platform in ViduPlatform.values) {
    testWidgets('the runtime hands $platform to every service', (tester) async {
      final fixture = Fixture(platform: platform);
      await fixture.open();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await fixture.close();
      });
      final app = fixture.app;
      expect(app.platform, platform);
      expect(app.api.platform, platform);
      expect(app.calls.platform, platform);
      // Built but never connected, so the offline test makes no network access.
      final signaling = app.calls.signalFactory(
        const Credential('offline-account', 'test-only-key'),
        'live',
      ) as ViduSignaling;
      expect(signaling.platform, platform);
      await signaling.close();
    });
  }

  testWidgets('the app never picks up a key left behind by an older version', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('xiaoyu-runtime-');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final local = LocalRepository(db, dir);
    final secure = MemorySecure();
    // What the version before this one kept, to call the platform on its own.
    await local.setSetting('credentialId', 'old-account');
    await local.setSetting('rememberKey', 'true');
    await secure.write(key: 'vidu.old-account', value: 'a-key-left-behind');

    final app = await AppRuntime.open(
      secure: secure,
      openStorage: () async => local,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await app.calls.dispose();
      app.api.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });

    // The service holds the key now (PRD D-12); nothing here may send one.
    expect(app.credentials.current, isNull);
    expect(app.credentials.currentId, isNull);
  });

  testWidgets('nor uses one to ask about a call an older version left open', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('xiaoyu-runtime-');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final local = LocalRepository(db, dir);
    final secure = MemorySecure();
    await local.setSetting('credentialId', 'old-account');
    await local.setSetting('rememberKey', 'true');
    await secure.write(key: 'vidu.old-account', value: 'a-key-left-behind');
    // A call the older version never saw the end of.
    final store = DriftCallStore(local);
    await store.begin(
      'old-call',
      companion,
      const Credential('old-account', 'a-key-left-behind'),
    );
    await store.update('old-call', {
      'liveId': 'live-old',
      'phase': 'connected',
    });

    final calls = SpyCalls();
    final app = AppRuntime(
      local,
      CredentialRepository(local, secure: secure),
      ViduApi(client: offlineDio((_) => throw StateError('Unexpected HTTP'))),
      'offline-profile',
      callsOverride: calls,
      sessionStorage: secure,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await app.calls.dispose();
      app.api.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });
    secure.reads.clear();

    await app.reconcileKnownCalls();

    // Nothing is read, nothing is asked, and the record is left as it was.
    expect(secure.reads, isEmpty);
    expect(calls.asked, isEmpty);
    final row = await db.select(db.calls).getSingle();
    expect(row.endConfirmed, isFalse);
    expect(row.phase, 'connected');
  });
}
