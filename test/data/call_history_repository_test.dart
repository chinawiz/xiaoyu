import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/call_history_repository.dart';
import 'package:xiaoyu/data/local/database.dart' hide Character;
import 'package:xiaoyu/data/local/hosted_character_cache.dart';
import 'package:xiaoyu/domain/call_ports.dart';
import 'package:xiaoyu/domain/hosted_call.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart';

CallStatus call(
  String id, {
  String characterId = 'srv-role-1',
  String status = CallStatuses.settled,
  String? endReason = 'user_end',
  int? billed = 30,
}) => CallStatus(
  callId: id,
  characterId: characterId,
  status: status,
  createdAt: DateTime.utc(2026, 1, 1, 12),
  endReason: endReason,
  billedSeconds: billed,
  deductedSeconds: 30,
  uncoveredSeconds: 0,
);

void main() {
  late AppDatabase db;
  late FakeGatewayForHistory gateway;
  late CallHistoryRepository history;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    gateway = FakeGatewayForHistory();
    gateway.defaultHistory = CallHistoryPage(
      calls: [
        call('call-1'),
        call('call-2', characterId: 'srv-role-2'),
      ],
      nextCursor: '2026-01-01T11:00:00Z',
    );
    history = CallHistoryRepository(
      gateway: gateway,
      db: db,
      cache: HostedCharacterCache(db),
      accountId: () => 'user-1',
    );
  });
  tearDown(() => db.close());

  test('a page reads newest first, mirrored into the cache, portraits joined', () async {
    await HostedCharacterCache(db).save(
      'user-1',
      HostedCharacter(
        id: 'srv-role-1',
        revision: 1,
        name: '小遇',
        prompt: 'persona',
        imagePath: 'companion.png',
        avatarId: 'asset-1',
        assetStatus: AssetStatuses.success,
      ),
    );

    final page = await history.page();

    expect(page.fromCache, isFalse);
    expect(page.nextCursor, '2026-01-01T11:00:00Z');
    expect(page.entries, hasLength(2));
    expect(page.entries.first.call.callId, 'call-1');
    expect(page.entries.first.character.name, '小遇');
    expect(page.entries.first.cached, isTrue);
    // A character this device has not cached shows as a stub, never invented.
    expect(page.entries.last.character.name, isEmpty);
    expect(page.entries.last.character.id, 'srv-role-2');

    // The page is mirrored: the service's calls now live in the cache with the
    // settlement numbers the detail page reads.
    final rows = await (db.select(
      db.calls,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
    expect(rows, hasLength(2));
    expect(rows.first.serverCallId, 'call-1');
    expect(rows.first.phase, 'ended');
    expect(rows.first.endConfirmed, isTrue);
    expect(rows.first.billedSeconds, 30);
    expect(rows.first.deductedSeconds, 30);
    expect(jsonDecode(rows.first.characterSnapshot)['name'], '小遇');
  });

  test('an open call mirrors as pending and unconfirmed', () async {
    gateway.defaultHistory = CallHistoryPage(
      calls: [
        call(
          'call-3',
          status: CallStatuses.active,
          endReason: null,
          billed: null,
        ),
      ],
      nextCursor: null,
    );

    final page = await history.page();

    expect(page.nextCursor, isNull, reason: 'no older page');
    final row = await (db.select(db.calls)).getSingle();
    expect(row.phase, 'pending');
    expect(row.endConfirmed, isFalse);
    expect(row.billedSeconds, isNull);
  });

  test(
    'a call the coordinator opened is updated in place, not duplicated',
    () async {
      final store = FakeStoreForHistory(db);
      // The coordinator's own row for the call it is running right now.
      await store.begin(
        'local-attempt-1',
        const Character(id: 'srv-role-1', name: '小遇', persona: 'persona'),
        ownerId: 'user-1',
        idempotencyKey: 'key-1',
      );
      await store.update('local-attempt-1', {
        'serverCallId': 'call-1',
        'serverStatus': CallStatuses.active,
        'phase': 'connected',
      });

      gateway.defaultHistory = CallHistoryPage(
        calls: [call('call-1', status: CallStatuses.settled)],
        nextCursor: null,
      );
      await history.page();

      final rows = await db.select(db.calls).get();
      expect(rows, hasLength(1), reason: 'the live row is the history row');
      expect(rows.single.id, 'local-attempt-1');
      expect(rows.single.phase, 'ended');
      expect(rows.single.serverStatus, 'settled');
      expect(rows.single.endConfirmed, isTrue);
      expect(rows.single.idempotencyKey, 'key-1', reason: 'untouched');
    },
  );

  test('an older page asks with the cursor it was given', () async {
    await history.page(before: '2026-01-01T11:00:00Z');
    expect(gateway.requests.single.before, DateTime.utc(2026, 1, 1, 11));
  });

  test('an unreachable service answers from the cache instead', () async {
    // The portrait the cache holds, mirrored with the first page.
    await HostedCharacterCache(db).save(
      'user-1',
      HostedCharacter(
        id: 'srv-role-1',
        revision: 1,
        name: '小遇',
        prompt: 'persona',
        imagePath: 'companion.png',
        avatarId: 'asset-1',
        assetStatus: AssetStatuses.success,
      ),
    );
    gateway.defaultHistory = CallHistoryPage(
      calls: [call('call-1')],
      nextCursor: null,
    );
    await history.page();
    gateway.failures.add(const AppFailure('network'));

    final page = await history.page();

    expect(page.fromCache, isTrue);
    expect(page.nextCursor, isNull);
    expect(page.entries.single.call.callId, 'call-1');
    expect(page.entries.single.character.name, '小遇');
  });

  test(
    'a refusal by name is raised, not papered over with the cache',
    () async {
      gateway.failures.add(const AppFailure('unauthorized', status: 401));
      await expectLater(
        history.page(),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );
    },
  );
}

/// A gateway that answers history from a script and records what was asked.
class FakeGatewayForHistory implements CallGateway {
  CallHistoryPage defaultHistory = const CallHistoryPage(
    calls: [],
    nextCursor: null,
  );
  final failures = <Object>[];
  final requests = <({DateTime? before, int? limit})>[];

  @override
  Future<CallOpening> open({
    required String characterId,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<CallStatus> status(String callId) => throw UnimplementedError();

  @override
  Future<CallStatus> finish(String callId) => throw UnimplementedError();

  @override
  Future<CallTicket> renewTicket(String callId) => throw UnimplementedError();

  @override
  Future<Signaling> control(String callId, String ticket) =>
      throw UnimplementedError();

  @override
  Future<CallHistoryPage> history({DateTime? before, int? limit}) async {
    requests.add((before: before, limit: limit));
    if (failures.isNotEmpty) throw failures.removeAt(0);
    return defaultHistory;
  }
}

/// The little store slice the mirror test needs.
class FakeStoreForHistory {
  FakeStoreForHistory(this.db);
  final AppDatabase db;
  Future<void> begin(
    String callId,
    Character c, {
    required String ownerId,
    String? idempotencyKey,
  }) => db
      .into(db.calls)
      .insert(
        CallsCompanion.insert(
          id: callId,
          credentialId: ownerId,
          characterId: c.id,
          characterSnapshot: jsonEncode(c.toJson()),
          phase: 'creating',
          createdAt: DateTime.now().toUtc(),
          idempotencyKey: Value(idempotencyKey),
        ),
      );

  Future<void> update(String callId, Json fields) =>
      (db.update(db.calls)..where((t) => t.id.equals(callId))).write(
        CallsCompanion(
          serverCallId: fields.containsKey('serverCallId')
              ? Value(fields['serverCallId'] as String?)
              : const Value.absent(),
          serverStatus: fields.containsKey('serverStatus')
              ? Value(fields['serverStatus'] as String?)
              : const Value.absent(),
          phase: fields.containsKey('phase')
              ? Value(fields['phase'] as String)
              : const Value.absent(),
        ),
      );
}
