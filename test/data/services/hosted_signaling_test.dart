import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/services/hosted_signaling.dart';
import 'package:xiaoyu/domain/models.dart';

class SocketDouble extends Stream<Object?> implements WebSocket {
  final source = StreamController<Object?>.broadcast();
  final sent = <String>[];
  bool closed = false;
  @override
  int get readyState => closed ? WebSocket.closed : WebSocket.open;
  @override
  Duration? pingInterval;
  @override
  void add(Object? data) {
    sent.add(data as String);
  }

  @override
  Future<void> close([int? code, String? reason]) async {
    closed = true;
  }

  @override
  StreamSubscription<Object?> listen(
    void Function(Object?)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => source.stream.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const callId = 'aa1b2c3d-4e5f-4a1b-8c9d-0e1f2a3b4c5d';

  test('the control channel joins by call id with both credentials in headers', () async {
    final socket = SocketDouble();
    String? url;
    Map<String, String>? headers;
    final signal = HostedSignaling(
      baseUrl: 'https://service.test',
      callId: callId,
      ticket: 'one-time-ticket',
      accessToken: 'test-access',
      connector: (u, h) async {
        url = u;
        headers = h;
        return socket;
      },
    );
    final events = <Json>[];
    final sub = signal.events.listen(events.add);
    await signal.connect();

    final uri = Uri.parse(url!);
    expect(uri.scheme, 'wss');
    expect(uri.host, 'service.test');
    expect(uri.path, '/v1/calls/$callId/ws');
    expect(
      uri.queryParameters,
      isEmpty,
      reason: 'credentials stay out of the URL',
    );
    final sentHeaders = headers!;
    expect(sentHeaders['x-call-ticket'], 'one-time-ticket');
    expect(sentHeaders['Authorization'], 'Bearer test-access');
    expect(
      socket.pingInterval,
      isNotNull,
      reason: 'the socket keeps itself alive',
    );

    // The backend's own event frames carry no `type`; the app tells them apart
    // by `from` and reads them all.
    socket.source.add(
      jsonEncode({
        'from': 'backend',
        'event': 'active',
        'billing_started_at': '2026-01-01T12:00:00Z',
      }),
    );
    // Platform frames ride through as they were sent.
    socket.source.add(
      jsonEncode({
        'type': 10,
        'live_id': 'platform-live',
        'conn_id': 'backend-conn',
        'seq_id': 4,
        'payload': {'text': 'hello'},
      }),
    );
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(2));
    expect(events.first['event'], 'active');
    expect(events.last['type'], 10);

    // A frame that cannot be read is named, never thrown away silently.
    socket.source.add('not-json');
    await Future<void>.delayed(Duration.zero);
    expect(events.last, {'type': -2});

    // Binary frames are forbidden; the app neither sends nor reads them.
    socket.source.add([1, 2, 3]);
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(3));

    await socket.source.close();
    await Future<void>.delayed(Duration.zero);
    expect(events.last, {
      'type': -1,
    }, reason: 'a dropped socket is a lost connection');
    await signal.close();
    await sub.cancel();
    expect(socket.closed, isTrue);
  });

  test(
    'only the whitelisted commands leave the app, each one numbered',
    () async {
      final socket = SocketDouble();
      final signal = HostedSignaling(
        baseUrl: 'https://service.test',
        callId: callId,
        ticket: 't',
        accessToken: 'a',
        connector: (_, _) async => socket,
      );
      await signal.connect();

      signal.send(5, <String, dynamic>{
        'hangup': <String, dynamic>{'hangup_reason': 'user_end'},
      });
      signal.send(7, <String, dynamic>{});
      signal.send(97, <String, dynamic>{'session_update': <String, dynamic>{}});
      signal.send(101, <String, dynamic>{'text_action': <String, dynamic>{}});
      signal.send(102, <String, dynamic>{'text_dialog': <String, dynamic>{}});
      final frames = socket.sent
          .map((frame) => jsonDecode(frame) as Map<String, dynamic>)
          .toList();
      expect(frames.map((frame) => frame['type']), [5, 7, 97, 101, 102]);
      expect(frames.map((frame) => frame['seq_id']), [1, 2, 3, 4, 5]);
      expect(frames.last['payload'], <String, dynamic>{
        'text_dialog': <String, dynamic>{},
      });

      // The server digests acknowledgements itself; initialization is its job too.
      // Sending either only earns a rejection frame from the backend.
      for (final type in [1, 2, 6, 9, 10, 103]) {
        expect(
          () => signal.send(type, {}),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'frameNotAllowed'),
          ),
          reason: 'type $type is not the app\'s to send',
        );
      }
      expect(socket.sent, hasLength(5));
      await socket.source.close();
      await signal.close();
    },
  );

  test(
    'sending on a lost channel is a connection failure, not a crash',
    () async {
      final socket = SocketDouble();
      final signal = HostedSignaling(
        baseUrl: 'https://service.test',
        callId: callId,
        ticket: 't',
        accessToken: 'a',
        connector: (_, _) async => socket,
      );
      await signal.connect();
      await socket.source.close();
      socket.closed = true;
      expect(
        () => signal.send(102, {}),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'connectionLost'),
        ),
      );
      await signal.close();
    },
  );

  test('a timed-out connection closes the late socket behind it', () async {
    final pending = Completer<WebSocket>(), socket = SocketDouble();
    final signal = HostedSignaling(
      baseUrl: 'https://service.test',
      callId: callId,
      ticket: 't',
      accessToken: 'a',
      connector: (_, _) => pending.future,
      connectTimeout: const Duration(milliseconds: 1),
    );
    await expectLater(signal.connect(), throwsA(isA<AppFailure>()));
    pending.complete(socket);
    await Future<void>.delayed(Duration.zero);
    expect(socket.closed, isTrue);
    await signal.close();
    await socket.source.close();
  });

  test('closing while connecting never attaches to a late socket', () async {
    final pending = Completer<WebSocket>(), socket = SocketDouble();
    final signal = HostedSignaling(
      baseUrl: 'https://service.test',
      callId: callId,
      ticket: 't',
      accessToken: 'a',
      connector: (_, _) => pending.future,
    );
    final connecting = signal.connect();
    await signal.close();
    pending.complete(socket);
    await connecting;
    expect(socket.closed, isTrue);
    await socket.source.close();
  });

  test(
    'socket errors surface as connection-lost without raw diagnostics',
    () async {
      final socket = SocketDouble();
      final signal = HostedSignaling(
        baseUrl: 'https://service.test',
        callId: callId,
        ticket: 't',
        accessToken: 'a',
        connector: (_, _) async => socket,
      );
      final events = <Json>[];
      final sub = signal.events.listen(events.add);
      await signal.connect();
      socket.source.addError(StateError('private diagnostics'));
      await Future<void>.delayed(Duration.zero);
      expect(events.single, {'type': -1});
      await signal.close();
      await sub.cancel();
      await socket.source.close();
    },
  );

  test('a build with no service address has no channel to join', () async {
    final signal = HostedSignaling(
      baseUrl: '',
      callId: callId,
      ticket: 't',
      accessToken: 'a',
      connector: (_, _) => throw StateError('never reached'),
    );
    await expectLater(
      signal.connect(),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'serviceNotConfigured'),
      ),
    );
  });
}
