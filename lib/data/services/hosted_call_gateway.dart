import '../../domain/call_ports.dart';
import '../../domain/hosted_call.dart';
import '../../domain/hosted_ports.dart';
import 'hosted_signaling.dart';

/// The hosted call chain as one object: every method carries its own access
/// token through the session ([HostedSession.authorized]), and the control
/// channel it hands back joins `GET /v1/calls/{id}/ws` with a one-time ticket.
/// Nothing here repeats a call on its own — creating is billable (CALL-15).
class HostedCallGateway implements CallGateway {
  HostedCallGateway({
    required this.api,
    required this.session,
    required this.baseUrl,
    Signaling Function(String callId, String ticket, String accessToken)?
    connectControl,
  }) : _connectControl =
           connectControl ??
           ((callId, ticket, accessToken) => HostedSignaling(
             baseUrl: baseUrl,
             callId: callId,
             ticket: ticket,
             accessToken: accessToken,
           ));

  final HostedApi api;
  final HostedSession session;

  /// The address the control channel joins; empty when this build names no
  /// service.
  final String baseUrl;
  final Signaling Function(String, String, String) _connectControl;

  @override
  Future<CallOpening> open({
    required String characterId,
    required String idempotencyKey,
  }) => session.authorized(
    (accessToken) => api.createCall(
      accessToken,
      characterId: characterId,
      idempotencyKey: idempotencyKey,
    ),
  );

  @override
  Future<CallStatus> status(String callId) =>
      session.authorized((accessToken) => api.callDetail(accessToken, callId));

  @override
  Future<CallStatus> finish(String callId) =>
      session.authorized((accessToken) => api.endCall(accessToken, callId));

  @override
  Future<void> delete(String callId) =>
      session.authorized((accessToken) => api.deleteCall(accessToken, callId));

  @override
  Future<CallTicket> renewTicket(String callId) =>
      session.authorized((accessToken) => api.callTicket(accessToken, callId));

  @override
  Future<Signaling> control(String callId, String ticket) =>
      session.authorized<Signaling>(
        (accessToken) async => _connectControl(callId, ticket, accessToken),
      );

  @override
  Future<CallHistoryPage> history({DateTime? before, int? limit}) =>
      session.authorized(
        (accessToken) =>
            api.callHistory(accessToken, before: before, limit: limit),
      );

  @override
  Future<List<CallTranscript>> messages(
    String callId, {
    int? after,
    int? limit,
  }) => session.authorized(
    (accessToken) =>
        api.callMessages(accessToken, callId, after: after, limit: limit),
  );
}
