import 'call_ports.dart';
import 'models.dart';

/// The call status words the service may send (DESIGN §5.2). Anything else is an
/// answer this build cannot read.
class CallStatuses {
  const CallStatuses._();
  static const created = 'created';
  static const provisioning = 'provisioning';
  static const prepared = 'prepared';
  static const active = 'active';
  static const ending = 'ending';
  static const settled = 'settled';
  static const failed = 'failed';
  static const unknown = 'unknown';

  /// The words the service may send. A status outside them reads as `protocol`.
  static const serverWords = {
    created,
    provisioning,
    prepared,
    active,
    ending,
    settled,
    failed,
    unknown,
  };

  /// A call the service can still bring up or carry media on.
  static const openWords = {created, provisioning, prepared, active};

  /// A call whose money is final.
  static const finishedWords = {settled, failed};
}

/// One call as the creation answer carries it (POST /v1/calls, 201 or the 200
/// replay of the same idempotency key). The RTC facts join Agora with; all four
/// words are strings and `userId` stays exactly as the platform signed it.
class CallOpening {
  const CallOpening({
    required this.callId,
    required this.status,
    required this.rtc,
    required this.ticket,
    required this.ticketExpiresAt,
    required this.deadlineAt,
    required this.createdAt,
    required this.repeated,
  });

  /// The service's id for the call. The control channel and every call API
  /// address the call by it.
  final String callId;

  /// The service's status word (`created`…`unknown`).
  final String status;

  /// `{app_id, channel_id, user_id, token}`, all strings; empty when the
  /// service sent none.
  final Json rtc;

  /// The one-time control-channel ticket. Only a fresh creation (HTTP 201)
  /// carries one; a replay (200) does not hand it out a second time.
  final String? ticket;
  final DateTime? ticketExpiresAt;
  final DateTime? deadlineAt;
  final DateTime createdAt;

  /// True when the service answered a repeated submission of the same
  /// idempotency key with the call it already had (HTTP 200), so nothing was
  /// created twice.
  final bool repeated;
}

/// One call's state and settlement numbers, as the detail answer spells them
/// (GET /v1/calls/{id}; the end answer carries the same shape). The billed
/// seconds arrive only once settlement has run (QUOTA-05).
class CallStatus {
  const CallStatus({
    required this.callId,
    required this.characterId,
    required this.status,
    required this.createdAt,
    this.endReason,
    this.viduEndReason,
    this.billedSeconds,
    required this.deductedSeconds,
    required this.uncoveredSeconds,
    this.deadlineAt,
  });
  final String callId, characterId, status;
  final DateTime createdAt;

  /// The service's end reason (PRD §9 END-01..10) once the call has one.
  final String? endReason, viduEndReason;
  final int? billedSeconds;
  final int deductedSeconds, uncoveredSeconds;
  final DateTime? deadlineAt;

  /// While the call can still come alive or carry media.
  bool get open => CallStatuses.openWords.contains(status);

  /// When the service has finished the call and its money for good.
  bool get finished => CallStatuses.finishedWords.contains(status);
}

/// A one-time ticket for the control channel, good for sixty seconds (CALL-19).
class CallTicket {
  const CallTicket({required this.ticket, required this.expiresAt});
  final String ticket;
  final DateTime expiresAt;
}

/// One transcript line as the service keeps it (GET /v1/calls/{id}/messages),
/// numbered from 1 within the call.
class CallTranscript {
  const CallTranscript({
    required this.seq,
    required this.speaker,
    required this.content,
  });
  final int seq;
  final String speaker, content;
}

/// One page of the account's call history, newest first. A `null` cursor means
/// there is nothing older.
class CallHistoryPage {
  const CallHistoryPage({required this.calls, required this.nextCursor});
  final List<CallStatus> calls;
  final String? nextCursor;
}

/// The hosted call chain as the coordinator uses it. Implementations carry the
/// access token themselves ([HostedSession.authorized]), so no caller here ever
/// sees one; `control` is what hands back the WebSocket signaling.
abstract interface class CallGateway {
  /// Creates one call. The idempotency key is the caller's own and is never
  /// reused across submissions; a failure is raised, never retried here —
  /// creating is billable (CALL-15).
  Future<CallOpening> open({
    required String characterId,
    required String idempotencyKey,
  });

  /// Reads one call's state and settlement back (GET /v1/calls/{id}).
  Future<CallStatus> status(String callId);

  /// Hangs the call up (POST /v1/calls/{id}/end). Idempotent: repeating it
  /// answers the call's current state without a second settlement (END-01).
  Future<CallStatus> finish(String callId);

  /// Erases one call from the account's history (DELETE /v1/calls/{id}). The
  /// service hides it from every device's pages; the settlement ledger stays,
  /// redacted (PRD §5 删除服务端生效, AUTH-10). A call still going refuses
  /// with `callActive` — hang up first.
  Future<void> delete(String callId);

  /// Mints a fresh one-time control-channel ticket (POST /v1/calls/{id}/ticket).
  /// Refuses with `callEnded` once the call has none to come back to.
  Future<CallTicket> renewTicket(String callId);

  /// Opens the control channel for [callId] with the one-time [ticket]. The
  /// connection carries its own access token; whoever holds the [Signaling]
  /// owns closing it.
  Future<Signaling> control(String callId, String ticket);

  /// The account's call history, one page at a time (GET /v1/calls). [before]
  /// is the previous page's `nextCursor`.
  Future<CallHistoryPage> history({DateTime? before, int? limit});

  /// One page of a call's transcript, ascending by sequence (GET
  /// /v1/calls/{id}/messages). [after] is the previous page's last `seq`.
  Future<List<CallTranscript>> messages(
    String callId, {
    int? after,
    int? limit,
  });
}
