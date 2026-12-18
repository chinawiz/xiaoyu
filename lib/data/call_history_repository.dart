import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/hosted_call.dart';
import '../domain/hosted_character.dart';
import '../domain/models.dart';
import 'local/database.dart' hide Character;
import 'local/hosted_character_cache.dart';

/// One entry the history page shows: the service's call joined with whatever
/// portrait and name this device's cache holds for its character.
class CallHistoryEntry {
  CallHistoryEntry({
    required this.call,
    required this.character,
    required this.cached,
  });

  /// The service's own record of the call: status, end reason, settlement.
  final CallStatus call;

  /// The character to show. A character this device has never cached shows as
  /// a stub with its id — the portrait and name come with the next cache sync,
  /// never invented here.
  final Character character;
  final bool cached;
}

/// One page of history. `fromCache` marks the offline answer: the cache keeps
/// what earlier pages brought, so an unreachable service still shows something
/// truthful, just possibly stale and without a cursor.
class CallHistoryPageData {
  const CallHistoryPageData({
    required this.entries,
    required this.nextCursor,
    required this.fromCache,
  });
  final List<CallHistoryEntry> entries;

  /// The `before` value for the next, older page; `null` when there is none.
  final String? nextCursor;
  final bool fromCache;
}

/// The account's call history as the page reads it (GET /v1/calls, newest
/// first, one page at a time), mirrored into the offline cache as it arrives.
///
/// The merge policy is deliberately simple: the service's page is the truth the
/// page shows, and each fetched page is written through into the local cache —
/// updating any row the coordinator already opened for the same call — so the
/// offline fallback, the detail page and the transcripts see the same rows.
/// The cache is never replayed on top of the service's answer, and rows the
/// account deleted elsewhere come back with the next page: deletion stays a
/// local act in this version.
class CallHistoryRepository {
  CallHistoryRepository({
    required this.gateway,
    required this.db,
    required this.cache,
    required this.accountId,
  });

  final CallGateway gateway;
  final AppDatabase db;
  final HostedCharacterCache cache;
  final String? Function() accountId;

  /// One page. [before] is the previous page's cursor. Only a failure to reach
  /// the service falls back to the cache; a refusal by name (an ended login,
  /// say) is raised for the page to show.
  Future<CallHistoryPageData> page({String? before, int limit = 20}) async {
    try {
      final parsed = before == null ? null : DateTime.parse(before);
      final result = await gateway.history(before: parsed, limit: limit);
      await _mirror(result.calls);
      final portraits = await _portraits();
      return CallHistoryPageData(
        entries: [for (final call in result.calls) _entry(call, portraits)],
        nextCursor: result.nextCursor,
        fromCache: false,
      );
    } on AppFailure catch (failure) {
      if (failure.code != 'network' && failure.code != 'serviceNotConfigured') {
        rethrow;
      }
      return _fromCache(limit);
    }
  }

  CallHistoryEntry _entry(
    CallStatus call,
    Map<String, HostedCharacter> portraits,
  ) {
    final cachedCharacter = portraits[call.characterId];
    return CallHistoryEntry(
      call: call,
      character:
          cachedCharacter?.toCharacter() ??
          Character(id: call.characterId, name: '', persona: ''),
      cached: cachedCharacter != null,
    );
  }

  /// The cache rows for the account, read once per page for the join. An empty
  /// map is normal: the characters sync may not have run yet.
  Future<Map<String, HostedCharacter>> _portraits() async {
    final account = accountId();
    if (account == null) return const {};
    return {
      for (final character in await cache.characters(account))
        character.id: character,
    };
  }

  /// The offline answer: what earlier pages and the coordinator have written,
  /// newest first. No cursor — the cache answers one window, not a walk.
  Future<CallHistoryPageData> _fromCache(int limit) async {
    final account = accountId();
    final characters = account == null
        ? const <String, HostedCharacter>{}
        : {
            for (final character in await cache.characters(account))
              character.id: character,
          };
    final rows =
        await (db.select(db.calls)
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(limit))
            .get();
    return CallHistoryPageData(
      entries: [
        for (final row in rows)
          CallHistoryEntry(
            call: CallStatus(
              callId: row.serverCallId ?? row.id,
              characterId: row.characterId,
              // The row, not the service, is all the offline window has: its
              // own words stand in, so an unconfirmed row stays unconfirmed.
              status: row.phase == CallStatuses.failed
                  ? CallStatuses.failed
                  : row.endConfirmed
                  ? (row.serverStatus ?? CallStatuses.settled)
                  : (row.serverStatus != null &&
                            CallStatuses.openWords.contains(row.serverStatus!)
                        ? row.serverStatus!
                        : CallStatuses.active),
              createdAt: row.createdAt,
              endReason: row.endReason,
              viduEndReason: row.viduEndReason,
              billedSeconds: row.billedSeconds,
              deductedSeconds: row.deductedSeconds ?? 0,
              uncoveredSeconds: row.uncoveredSeconds ?? 0,
              deadlineAt: row.deadlineAt,
            ),
            character: Character.fromJson(
              jsonObject(jsonDecode(row.characterSnapshot)),
            ),
            cached: characters[row.characterId] != null,
          ),
      ],
      nextCursor: null,
      fromCache: true,
    );
  }

  /// Writes the page into the cache: a row the coordinator opened for the same
  /// call is updated in place, a call this device has not seen gets a row of
  /// its own under the service's id.
  Future<void> _mirror(List<CallStatus> calls) async {
    if (calls.isEmpty) return;
    final account = accountId();
    for (final call in calls) {
      final updated =
          await (db.update(
            db.calls,
          )..where((t) => t.serverCallId.equals(call.callId))).write(
            CallsCompanion(
              phase: Value(_phaseOf(call)),
              endConfirmed: Value(!call.open),
              serverStatus: Value(call.status),
              endReason: call.endReason == null
                  ? const Value.absent()
                  : Value(call.endReason),
              viduEndReason: call.viduEndReason == null
                  ? const Value.absent()
                  : Value(call.viduEndReason),
              billedSeconds: call.billedSeconds == null
                  ? const Value.absent()
                  : Value(call.billedSeconds),
              deductedSeconds: Value(call.deductedSeconds),
              uncoveredSeconds: Value(call.uncoveredSeconds),
              deadlineAt: call.deadlineAt == null
                  ? const Value.absent()
                  : Value(call.deadlineAt),
            ),
          );
      if (updated > 0 || account == null) continue;
      final portrait = await cache.character(account, call.characterId);
      await db
          .into(db.calls)
          .insert(
            CallsCompanion.insert(
              id: call.callId,
              credentialId: account,
              characterId: call.characterId,
              characterSnapshot: jsonEncode(
                (portrait?.toCharacter() ??
                        Character(id: call.characterId, name: '', persona: ''))
                    .toJson(),
              ),
              phase: _phaseOf(call),
              createdAt: call.createdAt,
              serverCallId: Value(call.callId),
              serverStatus: Value(call.status),
              endConfirmed: Value(!call.open),
              endReason: Value(call.endReason),
              viduEndReason: Value(call.viduEndReason),
              billedSeconds: Value(call.billedSeconds),
              deductedSeconds: Value(call.deductedSeconds),
              uncoveredSeconds: Value(call.uncoveredSeconds),
              deadlineAt: Value(call.deadlineAt),
            ),
          );
    }
  }

  /// The service's status word behind the local phase word the pages know.
  String _phaseOf(CallStatus call) {
    if (call.status == CallStatuses.failed) return 'failed';
    if (call.open) return 'pending';
    return 'ended';
  }
}
