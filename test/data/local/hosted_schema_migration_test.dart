import 'dart:convert';
import 'dart:io';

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
      credentialId: 'old-credential',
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
        legacy.credentialId,
        legacy.name,
        jsonEncode(legacy.toJson()),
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

    // The upgraded store keeps the old rows and gains the hosted cache.
    final db = await open();
    expect(db.schemaVersion, 2);
    final local = LocalRepository(db, dir);
    final kept = (await local.character(legacy.id))!;
    expect(kept.toJson(), legacy.toJson());
    expect(await local.setting('profileId'), 'old-profile');
    expect(
      await db
          .customSelect('PRAGMA user_version')
          .getSingle()
          .then((r) => r.data['user_version']),
      2,
    );
    expect(
      db.allTables.map((t) => t.actualTableName),
      contains('hosted_characters'),
    );
    await db.close();

    // Reopening stays settled: the migration does not run twice or complain.
    final again = await open();
    expect(
      (await LocalRepository(again, dir).character(legacy.id))!.name,
      legacy.name,
    );
    await again.close();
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
