import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/services/hosted_api.dart';
import 'package:xiaoyu/domain/models.dart';

import '../../support/offline.dart';

// The shapes below are the ones the hosted service promises in its API contract
// (`contracts/openapi.yaml`). The client under test is generated from that contract;
// these tests check that what goes over the wire, and how answers are read, follow
// it. Every token here is made up.
const session = '3f1c9a52-6b7e-4d0a-9f21-5c8e7d4b1a02';
const user = '9b2d7e41-0c5f-4a3b-8e67-1d2f0a9c5b34';
const login = {
  'access_token': 'test-access',
  'refresh_token': 'test-refresh',
  'session_id': session,
  'expires_in': 900,
  'user': {'id': user, 'email': 'ada@example.com', 'nickname': null},
};
const config = {
  'app': {'min_version': '1.2.0', 'force_update_version': '1.0.0'},
  'features': {
    'purchase': false,
    'text_chat': true,
    'voice_switch_in_call': false,
  },
  'calls': {'max_seconds': 3600, 'min_balance_seconds': 60},
  'max_characters': 5,
  'announcement': {'title': '内测', 'body': '欢迎'},
};

/// One connection to the service, as the test hands it to the client. It notes every
/// request and whether the client closed it.
class Connection extends MemoryAdapter {
  Connection(super.respond, this.overall);
  final List<RequestOptions> overall;
  bool closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) {
    overall.add(options);
    return super.fetch(options, stream, cancelFuture);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

/// What the service answers, by path.
typedef Answers = FutureOr<ResponseBody> Function(RequestOptions request);

/// The service's side of the agreed answers.
Answers agreed(FutureOr<ResponseBody> Function(RequestOptions request) extra) =>
    (request) => switch (request.uri.path) {
      '/v1/auth/codes' => jsonBody({}, 202),
      '/v1/auth/tokens' => jsonBody(login),
      '/v1/auth/refresh' => jsonBody(login),
      '/v1/me' => jsonBody({
        ...login['user']! as Map<String, Object?>,
        'nickname': 'Ada',
      }),
      '/v1/config' => jsonBody(config),
      '/v1/quota' => jsonBody({'available_seconds': 300, 'frozen_seconds': 60}),
      '/v1/auth/sessions/$session' => ResponseBody.fromString('', 204),
      _ => extra(request),
    };

void main() {
  late DateTime now;

  /// A client whose every connection is answered by `respond`, the requests that went
  /// over them, and the connections themselves, in the order they were opened.
  (HostedClient, List<RequestOptions>, List<Connection>) service(
    Answers respond, {
    String baseUrl = 'https://service.test',
  }) {
    final sent = <RequestOptions>[];
    final connections = <Connection>[];
    return (
      HostedClient(
        baseUrl: baseUrl,
        now: () => now,
        connect: () {
          final connection = Connection(respond, sent);
          connections.add(connection);
          return Dio()..httpClientAdapter = connection;
        },
      ),
      sent,
      connections,
    );
  }

  /// The JSON body a request carried.
  Object? body(RequestOptions request) => jsonDecode(request.data as String);

  /// The failure a call ended in, or `null` if it did not fail.
  Future<AppFailure?> failureOf(Future<Object?> call) async {
    try {
      await call;
      return null;
    } on AppFailure catch (failure) {
      return failure;
    }
  }

  setUp(() => now = DateTime.utc(2026, 1, 1, 12));

  test(
    'asking for a code sends the address, and nothing that names a login',
    () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      await api.requestCode('ada@example.com');

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/v1/auth/codes');
      expect(body(request), {'email': 'ada@example.com'});
      expect(request.contentType, startsWith('application/json'));
      expect(request.headers.containsKey('authorization'), isFalse);
    },
  );

  test(
    'signing in sends the code and reads the login out of the answer',
    () async {
      final (api, sent, _) = service(agreed((_) => jsonBody({}, 500)));

      final tokens = await api.signIn(
        'ada@example.com',
        '042917',
        deviceName: 'Ada 的手机',
      );

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/v1/auth/tokens');
      expect(body(request), {
        'email': 'ada@example.com',
        'code': '042917',
        'device_name': 'Ada 的手机',
      });
      expect(request.headers.containsKey('authorization'), isFalse);
      expect(tokens.accessToken, 'test-access');
      expect(tokens.refreshToken, 'test-refresh');
      expect(tokens.sessionId, session);
      expect(tokens.expiresAt, now.add(const Duration(seconds: 900)));
      expect(tokens.account.id, user);
      expect(tokens.account.email, 'ada@example.com');
      expect(tokens.account.nickname, isNull);
    },
  );

  test(
    'a device name that was not given goes as the contract\'s default',
    () async {
      final (api, sent, _) = service(
        agreed((_) => throw StateError('unexpected')),
      );

      await api.signIn('ada@example.com', '042917');

      expect(body(sent.single), {
        'email': 'ada@example.com',
        'code': '042917',
        'device_name': '',
      });
    },
  );

  test('renewing sends the refresh token and reads the new login', () async {
    final (api, sent, _) = service(
      agreed((_) => throw StateError('unexpected')),
    );

    final tokens = await api.refresh('test-refresh');

    expect(sent.single.method, 'POST');
    expect(sent.single.uri.path, '/v1/auth/refresh');
    expect(body(sent.single), {'refresh_token': 'test-refresh'});
    expect(sent.single.headers.containsKey('authorization'), isFalse);
    expect(tokens.accessToken, 'test-access');
    expect(tokens.refreshToken, 'test-refresh');
    expect(tokens.sessionId, session);
    expect(tokens.account.id, user);
  });

  test('calls that need the login carry the access token', () async {
    final (api, sent, _) = service(
      agreed((_) => throw StateError('unexpected')),
    );

    final account = await api.account('test-access');
    final delivered = await api.config('test-access');
    final quota = await api.quota('test-access');
    await api.signOut(session, 'test-access');

    expect(sent.map((request) => '${request.method} ${request.uri.path}'), [
      'GET /v1/me',
      'GET /v1/config',
      'GET /v1/quota',
      'DELETE /v1/auth/sessions/$session',
    ]);
    for (final request in sent) {
      expect(request.headers['authorization'], 'Bearer test-access');
      expect(request.data, isNull);
    }
    expect(account.id, user);
    expect(account.email, 'ada@example.com');
    expect(account.nickname, 'Ada');
    expect(delivered.minVersion, '1.2.0');
    expect(delivered.forceUpdateVersion, '1.0.0');
    expect(delivered.purchaseEnabled, isFalse);
    expect(delivered.textChat, isTrue);
    expect(delivered.voiceSwitchInCall, isFalse);
    expect(delivered.maxCallSeconds, 3600);
    expect(delivered.minBalanceSeconds, 60);
    expect(delivered.maxCharacters, 5);
    expect(delivered.announcementTitle, '内测');
    expect(delivered.announcementBody, '欢迎');
    expect(quota.availableSeconds, 300);
    expect(quota.frozenSeconds, 60);
  });

  test('no announcement reads as none', () async {
    final (api, _, _) = service(
      (_) => jsonBody({...config, 'announcement': null}),
    );

    final delivered = await api.config('test-access');

    expect(delivered.announcementTitle, isNull);
    expect(delivered.announcementBody, isNull);
  });

  test('a refusal is reported by the name the service gives it', () async {
    final cases = [
      ('/v1/auth/tokens', 401, 'codeRejected'),
      ('/v1/auth/tokens', 400, 'emailInvalid'),
      ('/v1/auth/refresh', 401, 'refreshRejected'),
      ('/v1/me', 401, 'unauthorized'),
      ('/v1/auth/sessions/$session', 404, 'notFound'),
      ('/v1/me', 500, 'internal'),
    ];
    for (final (path, status, code) in cases) {
      final (api, _, _) = service((_) => jsonBody({'error': code}, status));

      final refused = switch (path) {
        '/v1/auth/tokens' => api.signIn('ada@example.com', '000000'),
        '/v1/auth/refresh' => api.refresh('test-refresh'),
        '/v1/auth/sessions/$session' => api.signOut(session, 'test-access'),
        _ => api.account('test-access'),
      };

      await expectLater(
        refused,
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', code)
              .having((e) => e.status, 'status', status),
        ),
        reason: '$path answering $status $code',
      );
    }
  });

  test('a refusal with a name this build does not know is reported as unknown', () async {
    // The status is one the contract lists for this call; only the name is new.
    final (api, _, _) = service((_) => jsonBody({'error': 'brandNew'}, 401));

    await expectLater(
      api.account('test-access'),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.code, 'code', 'unknown')
            .having((e) => e.status, 'status', 401),
      ),
    );
  });

  test('an answer that cannot be read is reported as such', () async {
    for (final answer in [
      jsonBody({'unexpected': true}),
      jsonBody('{not json'),
      ResponseBody.fromString(
        '',
        200,
        headers: {
          'content-type': ['application/json'],
        },
      ),
      jsonBody({...login, 'expires_in': '900'}),
    ]) {
      final (api, _, _) = service(
        (request) => switch (request.uri.path) {
          '/v1/auth/tokens' => answer,
          _ => jsonBody({}, 502),
        },
      );

      await expectLater(
        api.signIn('ada@example.com', '042917'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
      );
    }
  });

  test('a failure over a login that cannot be read names no token', () async {
    final (api, _, _) = service(
      (_) => jsonBody({...login, 'refresh_token': 7}),
    );

    final failure = await failureOf(api.signIn('ada@example.com', '042917'));

    expect(
      failure,
      isA<AppFailure>().having((e) => e.code, 'code', 'protocol'),
    );
    expect('$failure', isNot(contains('test-access')));
    expect('$failure', isNot(contains('test-refresh')));
  });

  test(
    'only a refusal that says so counts as the service turning a token away',
    () async {
      // Anything else with that status may come from somewhere between the app and the
      // service, and must not be mistaken for the service ending the login.
      final answers = [
        jsonBody({}, 401),
        jsonBody({'error': null}, 401),
        jsonBody({'message': 'denied'}, 401),
        ResponseBody.fromString('', 401),
        ResponseBody.fromString(
          '<html>401</html>',
          401,
          headers: {
            'content-type': ['text/html'],
          },
        ),
      ];
      for (final answer in answers) {
        final (api, _, _) = service((_) => answer);

        final refused = await failureOf(api.account('test-access'));

        expect(refused, isA<AppFailure>(), reason: 'answering $answer');
        expect(refused?.code, isNot(anyOf('unauthorized', 'refreshRejected')));
      }
      // The two kinds, spelled out: an answer that cannot be read, and one that is not
      // the service's.
      final (unreadable, _, _) = service((_) => jsonBody({}, 401));
      final (notTheService, _, _) = service(
        (_) => ResponseBody.fromString('', 401),
      );
      await expectLater(
        unreadable.account('test-access'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
      );
      await expectLater(
        notTheService.account('test-access'),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
      );
    },
  );

  test(
    'a status the contract does not list for a call reads as not reaching it',
    () async {
      for (final answer in [
        jsonBody({}, 502),
        jsonBody({'error': 'slowDown'}, 429),
        ResponseBody.fromString(
          '<html>Bad gateway</html>',
          502,
          headers: {
            'content-type': ['text/html'],
          },
        ),
        ResponseBody.fromString('', 503),
        ResponseBody.fromString(
          '<html>Sign in to the network</html>',
          200,
          headers: {
            'content-type': ['text/html'],
          },
        ),
      ]) {
        final (api, _, _) = service((_) => answer);

        await expectLater(
          api.account('test-access'),
          throwsA(
            isA<AppFailure>()
                .having((e) => e.code, 'code', 'network')
                .having((e) => e.status, 'status', isNull),
          ),
        );
      }
    },
  );

  test('a service that cannot be reached is a network failure', () async {
    final (api, _, _) = service(
      (_) => throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/v1/me'),
        reason: 'refused',
      ),
    );

    await expectLater(
      api.account('test-access'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
    );
  });

  test(
    'a client opened by a build that names no service says so on every call',
    () async {
      for (final api in [HostedClient.open(), HostedClient.open(baseUrl: '')]) {
        await expectLater(
          api.account('test-access'),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'serviceNotConfigured',
            ),
          ),
        );
      }
    },
  );

  test('with no address for the service, a call says so rather than blaming the network', () async {
    var opened = 0;
    final api = HostedClient(
      baseUrl: '',
      now: () => now,
      connect: () {
        opened++;
        return Dio();
      },
    );

    await expectLater(
      api.requestCode('ada@example.com'),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'serviceNotConfigured'),
      ),
    );
    await expectLater(
      api.account('test-access'),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'serviceNotConfigured'),
      ),
    );

    expect(opened, 0, reason: 'there is nowhere to connect to');
  });

  group('connections', () {
    test('are opened when first needed and kept', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      expect(connections, isEmpty);
      await api.requestCode('ada@example.com');
      await api.signIn('ada@example.com', '042917');
      await api.refresh('test-refresh');
      expect(connections, hasLength(1));
      expect(connections.single.closed, isFalse);

      await api.account('test-access');
      await api.config('test-access');
      await api.quota('test-access');
      await api.signOut(session, 'test-access');
      expect(connections, hasLength(2), reason: 'one more, for the login');
      expect(connections.every((c) => !c.closed), isTrue);
    });

    test('for the login are not handed to calls that carry no token', () async {
      final (api, sent, _) = service(agreed((_) => throw StateError('x')));

      await api.account('test-access');
      await api.requestCode('ada@example.com');

      expect(sent.last.headers.containsKey('authorization'), isFalse);
    });

    test('a new access token gets its own, and the one for the old token is closed', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      await api.account('first');
      await api.quota('first');
      await api.config('second');
      await api.account('second');

      expect(connections, hasLength(2));
      expect(connections.first.closed, isTrue);
      expect(connections.last.closed, isFalse);
      expect(
        connections.first.requests.map((r) => r.headers['authorization']),
        everyElement('Bearer first'),
      );
      expect(
        connections.last.requests.map((r) => r.headers['authorization']),
        everyElement('Bearer second'),
      );
    });

    test('repeat calls do not keep opening connections', () async {
      final (api, _, connections) = service(
        agreed((_) => throw StateError('x')),
      );

      for (var i = 0; i < 5; i++) {
        await api.account('test-access');
      }

      expect(connections, hasLength(1));
    });
  });
}
