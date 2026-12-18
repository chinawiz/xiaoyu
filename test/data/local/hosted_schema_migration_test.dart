import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/local/database.dart';
import 'package:xiaoyu/data/local/repositories.dart';
import 'package:xiaoyu/domain/models.dart' as domain;

// The v1 store this build grows out of, in the exact DDL schema version 1
// created (and nothing else): the upgrade must keep what it finds there.
const _v1Tables = [
  'CREATE TABLE IF NOT EXISTS "settings" ("key" TEXT NOT NULL,"value" TEXT NOT NULL, PRIMARY KEY ("key"))',
  'CREATE TABLE IF NOT EXISTS "characters" ("id" TEXT NOT NULL,"credential_id" TEXT NOT NULL,"name" TEXT NOT NULL,"config" TEXT NOT NULL,"updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE IF NOT EXISTS "calls" ("id" TEXT NOT NULL,"credential_id" TEXT NOT NULL,"character_id" TEXT NOT NULL,"character_snapshot" TEXT NOT NULL,"live_id" TEXT NULL,"phase" TEXT NOT NULL,"end_confirmed" INTEGER NOT NULL DEFAULT 0 CHECK ("end_confirmed" IN (0, 1)),"end_reason" TEXT NULL,"error_code" TEXT NULL,"created_at" INTEGER NOT NULL,"control_ready_at" INTEGER NULL,"local_released_at" INTEGER NULL,"billed_seconds" INTEGER NULL,"credits_cost" TEXT NULL, PRIMARY KEY ("id"), UNIQUE ("credential_id","live_id"))',
  'CREATE TABLE IF NOT EXISTS "messages" ("id" TEXT NOT NULL,"call_id" TEXT NOT NULL REFERENCES calls (id),"speaker" TEXT NOT NULL,"content" TEXT NOT NULL,"delivery" TEXT NOT NULL,"created_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// The one table version 2 added, in the exact DDL drift generates for it.
const _v2Table = [
  'CREATE TABLE IF NOT EXISTS "hosted_characters" ("account_id" TEXT NOT NULL,"id" TEXT NOT NULL,"name" TEXT NOT NULL,"summary" TEXT NOT NULL,"prompt" TEXT NOT NULL,"opening_prompt" TEXT NOT NULL,"action_style" TEXT NOT NULL,"voice_provider" TEXT NOT NULL,"voice_id" TEXT NOT NULL,"image_id" TEXT NOT NULL,"image_path" TEXT NOT NULL,"avatar_id" TEXT NOT NULL,"asset_status" TEXT NOT NULL,"official_character_id" TEXT NOT NULL,"revision" INTEGER NOT NULL,"updated_at" INTEGER NOT NULL, PRIMARY KEY ("account_id","id"))',
];

void main() {
  late Directory dir;
  late File file;

  Future<AppDatabase> open() async => AppDatabase.forTesting(
    NativeDatabase.createInBackground(file, logStatements: false),
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('xiaoyu-migrate-');
    file = File('${dir.path}/upgrade.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('v1 store upgrades in place and keeps its characters', () async {
    final legacy = const domain.Character(
      id: 'old-role',
      name: '旧角色',
      persona: '温柔的朋友',
      avatarId: 'old-asset',
      assetStatus: 'success',
      voice: 'Cherry',
    );
    final v1 = sqlite3.open(file.path);
    for (final ddl in _v1Tables) {
      v1.execute(ddl);
    }
    v1.execute(
      'INSERT INTO characters (id, credential_id, name, config, updated_at) '
      'VALUES (?, ?, ?, ?, ?)',
      [
        legacy.id,
        // The credential id a pre-hosted version wrote into its rows; the
        // column survives, nothing reads it any more.
        'old-credential',
        legacy.name,
        jsonEncode({...legacy.toJson(), 'credentialId': 'old-credential'}),
        DateTime.utc(2026, 1, 1).millisecondsSinceEpoch ~/ 1000,
      ],
    );
    v1.execute('INSERT INTO settings (key, value) VALUES (?, ?)', [
      'profileId',
      'old-profile',
    ]);
    v1.execute('PRAGMA user_version = 1');
    expect(v1.select('PRAGMA user_version').first['user_version'], 1);
    v1.close();

    // The upgraded store keeps the old rows and gains the hosted cache. The
    // legacy table itself stays readable (kept, never migrated away), read
    // here straight from the row: no code path serves it any more.
    final db = await open();
    expect(db.schemaVersion, 3);
    final keptRow = await (db.select(
      db.characters,
    )..where((t) => t.id.equals(legacy.id))).getSingle();
    expect(
      domain.Character.fromJson(domain.jsonObject(jsonDecode(keptRow.config)))
          .toJson(),
      legacy.toJson(),
    );
    expect(await LocalRepository(db, dir).setting('profileId'), 'old-profile');
    expect(
      await db
          .customSelect('PRAGMA user_version')
          .getSingle()
          .then((r) => r.data['user_version']),
      3,
    );
    expect(
      db.allTables.map((t) => t.actualTableName),
      contains('hosted_characters'),
    );
    await db.close();

    // Reopening stays settled: the migration does not run twice or complain.
    final again = await open();
    expect(
      (await (again.select(
        again.characters,
      )..where((t) => t.id.equals(legacy.id))).getSingle()).name,
      legacy.name,
    );
    await again.close();
  });

  test('a v2 store upgrades in place and keeps its call rows readable', () async {
    // A call a pre-hosted version recorded: it has no server identity and no
    // settlement numbers, and the upgrade must not invent any.
    final v2 = sqlite3.open(file.path);
    for (final ddl in [..._v1Tables, ..._v2Table]) {
      v2.execute(ddl);
    }
    final createdAt = DateTime.utc(2026, 3, 4, 8, 30);
    v2.execute(
      'INSERT INTO calls (id, credential_id, character_id, character_snapshot, '
      'live_id, phase, end_confirmed, end_reason, error_code, created_at, '
      'control_ready_at, local_released_at, billed_seconds, credits_cost) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'local-call-1',
        'old-credential',
        'old-role',
        '{"id":"old-role","name":"旧角色"}',
        'live-old',
        'ended',
        1,
        'user_end',
        null,
        createdAt.millisecondsSinceEpoch ~/ 1000,
        null,
        createdAt.millisecondsSinceEpoch ~/ 1000,
        120,
        '12',
      ],
    );
    v2.execute('PRAGMA user_version = 2');
    v2.close();

    final db = await open();
    expect(db.schemaVersion, 3);
    final row = await (db.select(
      db.calls,
    )..where((t) => t.id.equals('local-call-1'))).getSingle();
    expect(row.phase, 'ended');
    expect(row.endConfirmed, isTrue);
    expect(row.endReason, 'user_end');
    expect(row.billedSeconds, 120);
    expect(row.creditsCost, '12');
    expect(row.liveId, 'live-old');
    // The new hosted-call columns exist but stay unset: nothing was invented.
    expect(row.idempotencyKey, isNull);
    expect(row.serverCallId, isNull);
    expect(row.serverStatus, isNull);
    expect(row.viduEndReason, isNull);
    expect(row.deductedSeconds, isNull);
    expect(row.uncoveredSeconds, isNull);
    expect(row.deadlineAt, isNull);
    expect(
      await db
          .customSelect('PRAGMA user_version')
          .getSingle()
          .then((r) => r.data['user_version']),
      3,
    );

    // A hosted row can then use them: write one, read it back whole.
    await db
        .into(db.calls)
        .insert(
          CallsCompanion.insert(
            id: 'local-call-2',
            credentialId: 'user-1',
            characterId: 'srv-role-1',
            characterSnapshot: '{}',
            phase: 'creating',
            createdAt: DateTime.utc(2026, 3, 5),
            idempotencyKey: const Value('key-1'),
            serverCallId: const Value('srv-call-1'),
            serverStatus: const Value('active'),
          ),
        );
    final hosted = await (db.select(
      db.calls,
    )..where((t) => t.id.equals('local-call-2'))).getSingle();
    expect(hosted.idempotencyKey, 'key-1');
    expect(hosted.serverCallId, 'srv-call-1');
    await db.close();
  });

  test('the hosted cache partitions characters by account', () async {
    final db = await open();
    await db.batch((batch) {
      batch.insert(
        db.hostedCharacters,
        HostedCharactersCompanion.insert(
          accountId: 'user-1',
          id: 'srv-role-1',
          name: '一号',
          summary: '',
          prompt: 'persona',
          openingPrompt: '',
          actionStyle: '',
          voiceProvider: 'qwen_omni',
          voiceId: 'Serena',
          imageId: '',
          imagePath: '',
          avatarId: 'asset-1',
          assetStatus: 'success',
          officialCharacterId: '',
          revision: 2,
          updatedAt: DateTime.utc(2026),
        ),
      );
    });
    final second = HostedCharactersCompanion.insert(
      accountId: 'user-2',
      id: 'srv-role-1',
      name: '二号',
      summary: '',
      prompt: 'persona',
      openingPrompt: '',
      actionStyle: '',
      voiceProvider: 'qwen_omni',
      voiceId: 'Serena',
      imageId: '',
      imagePath: '',
      avatarId: '',
      assetStatus: 'draft',
      officialCharacterId: '',
      revision: 0,
      updatedAt: DateTime.utc(2026),
    );
    await db.into(db.hostedCharacters).insert(second);
    // Same server id, different account: two rows (PRD ID-03).
    expect(
      await (db.select(
        db.hostedCharacters,
      )..where((t) => t.accountId.equals('user-1'))).get(),
      hasLength(1),
    );
    expect(await db.select(db.hostedCharacters).get(), hasLength(2));
    await db.close();
  });
}
