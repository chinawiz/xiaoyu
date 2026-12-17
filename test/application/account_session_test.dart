import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/application/account_session.dart';
import 'package:xiaoyu/data/services/secure_login_store.dart';
import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/models.dart';

import '../support/fake_hosted_api.dart';
import '../support/offline.dart';

HostedTokens sessionTokens(
  String accessToken, {
  String refreshToken = 'refresh-1',
}) => HostedTokens(
  accessToken: accessToken,
  refreshToken: refreshToken,
  sessionId: 'session-1',
  expiresAt: DateTime.utc(2026, 1, 1, 12, 15),
  account: const Account(id: 'user-1', email: 'ada@example.com'),
);

void main() {
  late MemorySecure secure;
  late FakeHostedApi api;
  late DateTime now;
  late AccountSession session;

  setUp(() {
    secure = MemorySecure();
    api = FakeHostedApi();
    // The first token this clock hands out: it runs out at 12:15, so the
    // renewal tests can advance the clock past it.
    api.tokens = sessionTokens('access-1');
    now = DateTime.utc(2026, 1, 1, 12);
    session = AccountSession(
      api: api,
      store: SecureLoginStore(secure),
      now: () => now,
    );
    addTearDown(session.dispose);
  });

  test('signing in keeps the session and names the account', () async {
    await session.signIn('ada@example.com', '042917');

    expect(session.state.account?.id, 'user-1');
    expect(api.signInCalls, [('ada@example.com', '042917')]);
  });

  test(
    'the session survives a restart, and only the secure store holds it',
    () async {
      await session.signIn('ada@example.com', '042917');

      final restarted = AccountSession(
        api: api,
        store: SecureLoginStore(secure),
        now: () => now,
      );
      addTearDown(restarted.dispose);
      await restarted.restore();

      expect(restarted.state.account?.id, 'user-1');
      expect(restarted.state.toString(), isNot(contains('access-1')));
      expect(secure.values.keys.toList(), ['hosted.session']);
    },
  );

  test('an address is asked for a code once a minute at most', () async {
    await session.requestCode('ada@example.com');
    expect(session.state.codeRequestedAt, now);
    expect(session.state.pendingEmail, 'ada@example.com');

    now = now.add(const Duration(seconds: 59));
    await session.requestCode('ada@example.com');
    expect(api.codeRequests, ['ada@example.com']);

    now = now.add(const Duration(seconds: 1));
    await session.requestCode('ada@example.com');
    expect(api.codeRequests, ['ada@example.com', 'ada@example.com']);
  });

  test(
    'the minute waits per address, so a corrected typo can ask right away',
    () async {
      await session.requestCode('ada@exmaple.com');

      await session.requestCode('ada@example.com');

      expect(api.codeRequests, ['ada@exmaple.com', 'ada@example.com']);
    },
  );

  test('a failed request does not start the minute', () async {
    api.requestCodeFailure = const AppFailure('network');
    await expectLater(
      session.requestCode('ada@example.com'),
      throwsA(isA<AppFailure>()),
    );
    expect(session.state.codeRequestedAt, isNull);

    api.requestCodeFailure = null;
    await session.requestCode('ada@example.com');

    expect(api.codeRequests, ['ada@example.com', 'ada@example.com']);
    expect(session.state.codeRequestedAt, now);
  });

  test(
    'the session says when a code was last asked for, for every address',
    () async {
      final first = now;
      await session.requestCode('Ada@exmaple.com');
      now = now.add(const Duration(seconds: 10));
      final second = now;
      await session.requestCode('ada@example.com');

      // A page showing either address can keep that address's minute.
      expect(session.codeRequestedAt('ada@exmaple.com'), first);
      expect(session.codeRequestedAt(' ada@EXAMPLE.com '), second);
      expect(session.codeRequestedAt('bo@example.com'), isNull);
    },
  );

  test('the address is tidied up before it goes out, and so is the one signed in with', () async {
    await session.requestCode('  Ada@Example.COM ');
    await session.signIn(' Ada@Example.com ', '042917');

    expect(api.codeRequests, ['ada@example.com']);
    expect(api.signInCalls, [('ada@example.com', '042917')]);
  });

  test(
    'text that cannot be an address is refused without reaching the service',
    () async {
      for (final input in [
        'not an address',
        'ada@',
        '@example.com',
        'a@b',
        'a b@example.com',
        'a@@example.com',
      ]) {
        await expectLater(
          session.requestCode(input),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'emailInvalid'),
          ),
        );
        await expectLater(
          session.signIn(input, '042917'),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'emailInvalid'),
          ),
        );
      }

      expect(api.codeRequests, isEmpty);
      expect(api.signInCalls, isEmpty);
      expect(session.state.signedIn, isFalse);
    },
  );

  test('signing in ends the wait for a code', () async {
    await session.requestCode('ada@example.com');

    await session.signIn('ada@example.com', '042917');

    expect(session.state.codeRequestedAt, isNull);
    expect(session.state.pendingEmail, isNull);
  });

  group('calls that need the login', () {
    Future<HostedTokens?> stored() => SecureLoginStore(secure).load();

    test('go out with the access token', () async {
      await session.signIn('ada@example.com', '042917');

      final account = await session.authorized(api.account);

      expect(account.id, 'user-1');
      expect(api.authorizedCalls, ['access-1']);
      expect(api.refreshCalls, isEmpty);
    });

    test('an access token about to run out is traded in first, and the new one kept', () async {
      await session.signIn('ada@example.com', '042917');
      api.tokens = sessionTokens('access-2', refreshToken: 'refresh-2');
      now = now.add(const Duration(minutes: 15) - const Duration(seconds: 10));

      await session.authorized(api.account);

      expect(api.refreshCalls, ['refresh-1']);
      expect(api.authorizedCalls, ['access-2']);
      final kept = await stored();
      expect(kept?.accessToken, 'access-2');
      expect(kept?.refreshToken, 'refresh-2');
    });

    test(
      'calls needing a token at the same time wait for one renewal',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.tokens = sessionTokens('access-2', refreshToken: 'refresh-2');
        api.refreshGate = Completer<HostedTokens>();
        now = now.add(const Duration(minutes: 20));

        final first = session.authorized(api.account);
        final second = session.authorized(api.config);
        await Future<void>.delayed(Duration.zero);
        expect(api.refreshCalls, ['refresh-1']);

        api.refreshGate!.complete(api.tokens);
        await first;
        await second;

        expect(api.authorizedCalls, ['access-2', 'access-2']);
        expect(api.refreshCalls, ['refresh-1']);
      },
    );

    test(
      'a renewal the service refuses ends the login on this device',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.refreshFailure = const AppFailure('refreshRejected');
        now = now.add(const Duration(minutes: 20));

        await expectLater(
          session.authorized(api.account),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
          ),
        );

        expect(session.state.signedIn, isFalse);
        expect(await stored(), isNull);
        expect(api.authorizedCalls, isEmpty);
      },
    );

    test(
      'everyone waiting on a refused renewal is told the login ended',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.refreshGate = Completer<HostedTokens>();
        now = now.add(const Duration(minutes: 20));
        final refused = throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        );

        final first = expectLater(session.authorized(api.account), refused);
        final second = expectLater(session.authorized(api.config), refused);
        await Future<void>.delayed(Duration.zero);
        api.refreshGate!.completeError(const AppFailure('refreshRejected'));

        await first;
        await second;
        expect(api.refreshCalls, ['refresh-1']);
        expect(session.state.signedIn, isFalse);
      },
    );

    test(
      'a renewal that cannot reach the service leaves the login alone',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.refreshFailure = const AppFailure('network');
        now = now.add(const Duration(minutes: 20));

        await expectLater(
          session.authorized(api.account),
          throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
        );

        expect(session.state.signedIn, isTrue);
        expect((await stored())?.accessToken, 'access-1');
      },
    );

    test(
      'a token the service refuses is traded in once and the call tried again',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.tokens = sessionTokens('access-2', refreshToken: 'refresh-2');
        api.authorizedFailures.add(const AppFailure('unauthorized'));

        final account = await session.authorized(api.account);

        expect(account.id, 'user-1');
        expect(api.refreshCalls, ['refresh-1']);
        expect(api.authorizedCalls, ['access-1', 'access-2']);
      },
    );

    test('a call refused twice is reported, not tried a third time', () async {
      await session.signIn('ada@example.com', '042917');
      api.tokens = sessionTokens('access-2', refreshToken: 'refresh-2');
      api.authorizedFailures.addAll([
        const AppFailure('unauthorized'),
        const AppFailure('unauthorized'),
      ]);

      await expectLater(
        session.authorized(api.account),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );

      expect(api.refreshCalls, hasLength(1));
      expect(api.authorizedCalls, ['access-1', 'access-2']);
      expect(session.state.signedIn, isTrue);
    });

    test('a call that fails for another reason is neither traded in nor tried again', () async {
      await session.signIn('ada@example.com', '042917');
      api.authorizedFailures.add(const AppFailure('network'));

      await expectLater(
        session.authorized(api.account),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'network')),
      );

      expect(api.refreshCalls, isEmpty);
      expect(api.authorizedCalls, ['access-1']);
    });

    test(
      'a renewal that finishes after the session is disposed raises nothing',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.refreshGate = Completer<HostedTokens>();
        now = now.add(const Duration(minutes: 20));
        final pending = session.authorized(api.account);
        await Future<void>.delayed(Duration.zero);

        session.dispose();
        api.refreshGate!.complete(api.tokens);

        await pending;
      },
    );

    test('a call first picks up the login kept from the last run', () async {
      await SecureLoginStore(secure).save(sessionTokens('access-1'));
      final fresh = AccountSession(
        api: api,
        store: SecureLoginStore(secure),
        now: () => now,
      );
      addTearDown(fresh.dispose);

      final account = await fresh.authorized(api.account);

      expect(account.id, 'user-1');
      expect(api.authorizedCalls, ['access-1']);
      expect(fresh.state.signedIn, isTrue);
    });

    test('a kept login that cannot be read is dropped rather than failing every call', () async {
      secure.values['hosted.session'] = '{not json';
      final fresh = AccountSession(
        api: api,
        store: SecureLoginStore(secure),
        now: () => now,
      );
      addTearDown(fresh.dispose);

      await fresh.restore();
      await expectLater(
        fresh.authorized(api.account),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );

      expect(fresh.state.signedIn, isFalse);
      expect(await SecureLoginStore(secure).load(), isNull);
    });

    test('with nobody signed in, the service is not asked', () async {
      await expectLater(
        session.authorized(api.account),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );

      expect(api.authorizedCalls, isEmpty);
      expect(api.refreshCalls, isEmpty);
    });
  });

  group('signing out', () {
    test('ends the login here and tells the service', () async {
      await session.signIn('ada@example.com', '042917');

      await session.signOut();

      expect(api.signOutCalls, [('session-1', 'access-1')]);
      expect(session.state.signedIn, isFalse);
      expect(await SecureLoginStore(secure).load(), isNull);
    });

    test(
      'ends the login here even when the service cannot be reached',
      () async {
        await session.signIn('ada@example.com', '042917');
        api.signOutFailure = const AppFailure('network');

        await session.signOut();

        expect(session.state.signedIn, isFalse);
        expect(await SecureLoginStore(secure).load(), isNull);
      },
    );

    test('afterwards the tokens are gone and no call can be made', () async {
      await session.signIn('ada@example.com', '042917');
      await session.signOut();

      await expectLater(
        session.authorized(api.account),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );

      expect(api.authorizedCalls, isEmpty);
    });

    test('first picks up the login kept from the last run', () async {
      await SecureLoginStore(secure).save(sessionTokens('access-1'));
      final fresh = AccountSession(
        api: api,
        store: SecureLoginStore(secure),
        now: () => now,
      );
      addTearDown(fresh.dispose);

      await fresh.signOut();

      expect(api.signOutCalls, [('session-1', 'access-1')]);
      expect(fresh.state.signedIn, isFalse);
      expect(await SecureLoginStore(secure).load(), isNull);
    });

    test('with nobody signed in, the service is not asked', () async {
      await session.signOut();

      expect(api.signOutCalls, isEmpty);
    });
  });
}
