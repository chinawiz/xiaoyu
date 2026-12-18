import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:xiaoyu/data/local/database.dart';
import 'package:xiaoyu/data/local/hosted_character_cache.dart';
import 'package:xiaoyu/data/local/repositories.dart';
import 'package:xiaoyu/data/local/call_store.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart' as domain;
import 'package:xiaoyu/domain/voice_catalog.dart';

import '../../support/offline.dart';

/// The hosted row the cache keeps: what a confirmed save leaves behind.
const hosted = HostedCharacter(
  id: 'srv-character',
  revision: 1,
  name: 'Offline',
  prompt: 'Kind companion',
  avatarId: 'avatar',
  assetStatus: AssetStatuses.success,
  voice: VoiceSelection(VoiceProvider.doubao, 'zh_female_vv_uranus_bigtts'),
);

void main() {
  late Directory dir;
  late AppDatabase db;
  late LocalRepository local;
  late DriftCallStore calls;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('xiaoyu-storage-');
    db = AppDatabase.forTesting(
      NativeDatabase(File('${dir.path}/test.sqlite')),
    );
    local = LocalRepository(db, dir);
    calls = DriftCallStore(local);
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });
  test('Doubao voice and provider survive SQLite reopen and call snapshot persistence', () async {
    final doubao = hosted;
    await HostedCharacterCache(db).save('account', doubao);
    await calls.begin('doubao-call', doubao.toCharacter(), ownerId: 'account');
    await db.close();
    db = AppDatabase.forTesting(
      NativeDatabase(File('${dir.path}/test.sqlite')),
    );
    local = LocalRepository(db, dir);
    final restored = (await HostedCharacterCache(db)
        .character('account', hosted.id))!;
    expect(restored.voice.provider, VoiceProvider.doubao);
    expect(restored.voice.id, doubao.voice.id);
    expect(restored.id, hosted.id);
    expect(
      restored.copyWith(name: 'Changed').voice.provider,
      VoiceProvider.doubao,
    );
    final snapshot = (await local.watchCalls().first).single.characterSnapshot;
    expect(snapshot, contains('"voiceProvider":"doubao"'));
    expect(snapshot, contains(doubao.voice.id));
    // The call session itself is the service's to assemble now; what the app
    // owes it is the voice and provider surviving a restart unchanged.
    expect(restored.voice.provider, VoiceProvider.doubao);
    domain.validateCharacterDetails(restored.toCharacter());
  });
  test('profile, character, message and usage survive closing and reopening SQLite', () async {
    final profile = await local.profileId();
    expect(await local.profileId(), profile);
    await HostedCharacterCache(db).save('account', hosted);
    await calls.begin('call', hosted.toCharacter(), ownerId: 'account');
    await calls.update('call', {
      'serverCallId': 'srv-call',
      'phase': 'connected',
      'readyAt': DateTime.utc(2026),
      'releasedAt': DateTime.utc(2026, 1, 2),
      'endReason': 'user_end',
      'error': 'network',
      'billedSeconds': 12,
      'creditsCost': '18',
    });
    await calls.message('call', 'message', 'user', 'Hello', 'sending');
    await calls.message('call', 'message', 'user', 'Hello', 'sent');
    expect(await calls.hasUnresolved(), isTrue);
    await db.close();
    db = AppDatabase.forTesting(
      NativeDatabase(File('${dir.path}/test.sqlite')),
    );
    local = LocalRepository(db, dir);
    calls = DriftCallStore(local);
    expect(await local.profileId(), profile);
    expect(
      (await HostedCharacterCache(db).character('account', hosted.id))!.name,
      'Offline',
    );
    expect(
      (await HostedCharacterCache(db).characters('account')).single.id,
      hosted.id,
    );
    expect((await local.watchCalls().first).single.creditsCost, '18');
    expect((await local.watchMessages('call').first).single.delivery, 'sent');
    await expectLater(
      local.deleteCall('call'),
      throwsA(isA<domain.AppFailure>()),
    );
    await calls.update('call', {'phase': 'ended', 'endConfirmed': true});
    expect(await calls.hasUnresolved(), isFalse);
    await local.deleteCall('call');
    expect(await local.watchMessages('call').first, isEmpty);
  });
  test('clearAccountData wipes every hosted mirror but keeps device settings', () async {
    await HostedCharacterCache(db).save('account', hosted);
    await calls.begin('call', hosted.toCharacter(), ownerId: 'account');
    await calls.update('call', {'phase': 'ended', 'endConfirmed': true});
    await calls.message('call', 'message', 'user', 'Hello', 'sent');
    await local.setSetting('language', 'zh');
    // The profile id the app writes on first open.
    await local.setSetting('profileId', 'device-profile');
    // An interrupted edit record: wiped with everything else about the account.
    await local.setSetting('hostedCharacterEdit.e1', '{"published": false}');

    await local.clearAccountData();

    expect(await HostedCharacterCache(db).characters('account'), isEmpty);
    expect(await local.watchCalls().first, isEmpty);
    expect(await local.watchMessages('call').first, isEmpty);
    expect(await local.setting('hostedCharacterEdit.e1'), isNull);
    // Not account data: the device's own choices stay.
    expect(await local.setting('language'), 'zh');
    expect(await local.setting('profileId'), isNotNull);
  });
  test('image import validates size/type and keeps relative paths', () async {
    final picked = File('${dir.path}/photo.png')..writeAsBytesSync([1, 2, 3]);
    final path = await local.importImage(XFile(picked.path), 'character');
    expect(path.startsWith('characters/character/'), isTrue);
    expect(local.image(path).existsSync(), isTrue);
    final invalid = File('${dir.path}/photo.txt')..writeAsStringSync('invalid');
    await expectLater(
      local.importImage(XFile(invalid.path), 'character'),
      throwsA(isA<domain.AppFailure>()),
    );
    await expectLater(
      local.importRemoteImage('http://example.invalid/a.png', 'character'),
      throwsA(isA<domain.AppFailure>()),
    );
  });
  test('remote images use a separate unauthenticated client and atomic file writes', () async {
    final client = offlineDio(
      (_) => jsonBody({}, 200)..headers['content-type'] = ['image/png'],
    );
    local = LocalRepository(db, dir, downloadClient: () => client);
    final path = await local.importRemoteImage(
      'https://example.invalid/photo.png',
      'character',
    );
    expect(local.image(path).existsSync(), isTrue);
    expect(
      (client.httpClientAdapter as MemoryAdapter).requests.single.headers
          .containsKey('Authorization'),
      isFalse,
    );
    expect(
      dir
          .listSync(recursive: true)
          .whereType<File>()
          .any((f) => f.path.endsWith('.tmp')),
      isFalse,
    );
    final bad = offlineDio((_) => jsonBody({}, 500));
    local = LocalRepository(db, dir, downloadClient: () => bad);
    await expectLater(
      local.importRemoteImage('https://example.invalid/photo.png', 'character'),
      throwsA(isA<domain.AppFailure>()),
    );
  });
}
