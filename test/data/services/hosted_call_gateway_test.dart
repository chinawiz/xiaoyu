import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/services/hosted_call_gateway.dart';
import 'package:xiaoyu/domain/call_ports.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';

import '../../support/fake_hosted_api.dart';

/// A session that hands out one fixed token and notes every call that came
/// through it, the way a renewed login would.
class _Session implements HostedSession {
  _Session(this.token, {this.accountId});
  final String token;
  @override
  final String? accountId;
  final authorizedCalls = <String>[];
  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async {
    authorizedCalls.add(token);
    return call(token);
  }
}

void main() {
  late FakeHostedApi api;
  late _Session session;
  late HostedCallGateway gateway;

  setUp(() {
    api = FakeHostedApi();
    session = _Session('token-1', accountId: 'user-1');
    gateway = HostedCallGateway(
      api: api,
      session: session,
      baseUrl: 'https://service.test',
    );
  });

  test('creating carries the session token and the caller key', () async {
    final opening = await gateway.open(
      characterId: 'srv-role-1',
      idempotencyKey: 'key-1',
    );

    expect(session.authorizedCalls.single, 'token-1');
    expect(api.createCallRequests.single, ('srv-role-1', 'key-1'));
    expect(opening.callId, api.opening.callId);
    expect(gateway.baseUrl, 'https://service.test');
  });

  test('status, finish, ticket and history all ride the same token', () async {
    final status = await gateway.status('call-1');
    final ended = await gateway.finish('call-1');
    final ticket = await gateway.renewTicket('call-1');
    final page = await gateway.history(limit: 5);

    expect(api.statusCalls, ['call-1']);
    expect(api.finishCalls, ['call-1']);
    expect(api.ticketRequests, ['call-1']);
    expect(api.historyRequests.single.$2, 5);
    expect(status.callId, api.callStatus.callId);
    expect(ended.status, api.callStatus.status);
    expect(ticket.ticket, api.ticket.ticket);
    expect(page.calls, api.historyPage.calls);
    expect(session.authorizedCalls, everyElement('token-1'));
  });

  test(
    'control hands the ticket and a live token to the channel builder',
    () async {
      Signaling? built;
      String? builtCallId, builtTicket, builtToken;
      final gated = HostedCallGateway(
        api: api,
        session: session,
        baseUrl: 'https://service.test',
        connectControl: (callId, ticket, accessToken) {
          builtCallId = callId;
          builtTicket = ticket;
          builtToken = accessToken;
          return built = _StubSignaling();
        },
      );

      final channel = await gated.control('call-1', 'one-time-ticket');

      expect(identical(channel, built), isTrue);
      expect(builtCallId, 'call-1');
      expect(builtTicket, 'one-time-ticket');
      expect(
        builtToken,
        'token-1',
        reason: 'the channel carries a usable token',
      );
    },
  );

  test('a refusal keeps its name through the session', () async {
    api.createCallFailure = const AppFailure('callActive', status: 409);

    await expectLater(
      gateway.open(characterId: 'srv-role-1', idempotencyKey: 'k'),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.code, 'code', 'callActive')
            .having((e) => e.status, 'status', 409),
      ),
    );
  });

  test('an unsigned-in session refuses before anything is sent', () async {
    // The app's own session throws `unauthorized` when nobody is signed in;
    // the gateway never mints a token of its own.
    final gateway = HostedCallGateway(
      api: api,
      session: _SignedOutSession(),
      baseUrl: 'https://service.test',
    );
    await expectLater(
      gateway.open(characterId: 'srv-role-1', idempotencyKey: 'k'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized')),
    );
    expect(api.createCallRequests, isEmpty);
  });
}

class _SignedOutSession implements HostedSession {
  @override
  String? get accountId => null;
  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async =>
      throw const AppFailure('unauthorized');
}

class _StubSignaling implements Signaling {
  @override
  Stream<Json> get events => throw UnimplementedError();
  @override
  Future<void> connect() => throw UnimplementedError();
  @override
  void send(int type, Json payload) => throw UnimplementedError();
  @override
  Future<void> close() async {}
}
