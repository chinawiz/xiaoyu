import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/hosted_call.dart';
import '../domain/hosted_character.dart';
import '../domain/models.dart';
import 'local/database.dart' hide Character;
import 'local/hosted_character_cache.dart';

/// How many transcript lines one page of GET /v1/calls/{id}/messages asks for
/// (the contract's own default page).
const transcriptPageSize = 100;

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
/// The cache is never replayed on top of the service's answer, and a call
/// deleted on this device is gone on the service itself (PRD §5 历史记录/详情:
/// 删除服务端生效), so no page brings it back anywhere.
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

  /// Erases one call everywhere: the service takes it out of the account's
  /// history first (the ledger keeps its redacted settlement — AUTH-10), then
  /// this device's mirrored rows go too. A call still going refuses with
  /// `callActive` and nothing local is touched.
  Future<void> delete(String callId) async {
    await gateway.delete(callId);
    final row =
        await (db.select(db.calls)..where(
              (t) => t.id.equals(callId) | t.serverCallId.equals(callId),
            ))
            .getSingleOrNull();
    if (row == null) return;
    await (db.delete(db.messages)..where((t) => t.callId.equals(row.id))).go();
    await (db.delete(db.calls)..where((t) => t.id.equals(row.id))).go();
  }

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

  // --- Transcript (CALL-12) ---

  /// One page of the call's transcript from the service (GET
  /// /v1/calls/{id}/messages, ascending by sequence; [after] is the previous
  /// page's last `seq`). Each fetched page is written through into the local
  /// messages table, the same write-through the call rows follow, so the
  /// offline fallback and this device's own observed lines end up in one place.
  /// The caller pages by passing the last line's [CallTranscript.seq] until a
  /// page comes back short.
  Future<List<CallTranscript>> serverMessages(
    String callId, {
    int? after,
    int limit = transcriptPageSize,
  }) async {
    final lines = await gateway.messages(callId, after: after, limit: limit);
    await _mirrorMessages(callId, lines);
    return lines;
  }

  /// The offline answer for a call's transcript: what this device observed
  /// during the call plus whatever earlier server pages were mirrored. A call
  /// is addressed by either id — the local row this device made or the
  /// service's id a history page carried. `null` when no row for the call
  /// exists here at all.
  Future<List<CallTranscript>?> localMessages(String callId) async {
    final row =
        await (db.select(db.calls)..where(
              (t) => t.id.equals(callId) | t.serverCallId.equals(callId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    final rows =
        await (db.select(db.messages)
              ..where((t) => t.callId.equals(row.id))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    return [
      for (var i = 0; i < rows.length; i++)
        CallTranscript(
          seq: i + 1,
          speaker: rows[i].speaker,
          content: rows[i].content,
        ),
    ];
  }

  /// Writes a server page into the local messages table under stable ids, so a
  /// page fetched again (after an offline read, say) updates in place instead
  /// of piling up. The call's local row is the anchor: for a call this device
  /// made it is the attempt's own row, for a mirrored one it carries the
  /// service's id. Without the row there is nothing to attach to — nothing was
  /// synced about this call here, and inventing one would lie about that.
  Future<void> _mirrorMessages(
    String callId,
    List<CallTranscript> lines,
  ) async {
    if (lines.isEmpty) return;
    final row =
        await (db.select(db.calls)..where(
              (t) => t.id.equals(callId) | t.serverCallId.equals(callId),
            ))
            .getSingleOrNull();
    if (row == null) return;
    for (final line in lines) {
      await db
          .into(db.messages)
          .insertOnConflictUpdate(
            MessagesCompanion.insert(
              id: '${row.id}:srv:${line.seq}',
              callId: row.id,
              speaker: line.speaker,
              content: line.content,
              delivery: 'received',
              // The contract gives a transcript line no timestamp; pages are
              // fetched and written in sequence order, so the arrival order is
              // the sequence order.
              createdAt: DateTime.now().toUtc(),
            ),
          );
    }
  }
}
