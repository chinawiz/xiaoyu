import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/presentation/account_providers.dart';
import 'package:xiaoyu/presentation/quota.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

/// A login as another account, which the fake service then hands out.
final anotherLogin = HostedTokens(
  accessToken: 'access-2',
  refreshToken: 'refresh-2',
  sessionId: 'session-2',
  expiresAt: DateTime.utc(2100),
  account: Account(id: 'user-2', email: 'bo@example.com'),
);

/// Lets frames pass until `done` holds. A few are always enough: the answer comes
/// from a fake, and the refresh is set going on the next frame.
Future<void> settle(WidgetTester tester, bool Function() done) async {
  for (var frames = 0; !done() && frames < 10; frames++) {
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'It never happened');
}

void main() {
  test('calling time is shown in minutes, never rounding up what there is', () {
    for (final (seconds, shown) in [
      (0, '0'),
      (5, '0'),
      (35, '0.5'),
      (60, '1'),
      (90, '1.5'),
      (119, '1.9'),
      (120, '2'),
      (3600, '60'),
      (5400, '90'),
    ]) {
      expect(minutesShown(seconds), shown, reason: '$seconds seconds');
    }
  });

  testWidgets(
    'the remaining calling time is read once for whoever is signed in',
    (tester) async {
      final api = FakeHostedApi()
        ..balance = const Quota(availableSeconds: 5400, frozenSeconds: 60);
      final fixture = Fixture(hosted: api);
      await fixture.open();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await fixture.close();
      });
      final container = fixture.container;
      // A page showing the remaining time keeps listening for it.
      final shown = container.listen(quotaProvider, (_, _) {});
      await settle(tester, () => container.read(quotaProvider).value != null);

      expect(container.read(quotaProvider).value?.availableSeconds, 5400);
      expect(api.authorizedCalls, ['access-1']);
      shown.close();
    },
  );

  testWidgets('it is read again when another account signs in', (tester) async {
    final api = FakeHostedApi();
    final fixture = Fixture(hosted: api);
    await fixture.open();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await fixture.close();
    });
    final container = fixture.container;
    final session = container.read(accountSessionProvider);
    // A page showing the remaining time keeps listening for it.
    final shown = container.listen(quotaProvider, (_, _) {});
    await settle(tester, () => container.read(quotaProvider).value != null);

    await session.signOut();
    await tester.pump();

    // With nobody signed in, the service is not asked and nothing is left to show.
    expect(api.authorizedCalls, ['access-1']);
    expect(
      container.read(quotaProvider).unwrapPrevious(),
      isA<AsyncError<Quota>>().having(
        (shown) => shown.error,
        'error',
        isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
      ),
    );

    // The other account has less calling time.
    api
      ..tokens = anotherLogin
      ..balance = const Quota(availableSeconds: 120, frozenSeconds: 0);
    await session.signIn('bo@example.com', '042917');
    await settle(
      tester,
      () => container.read(quotaProvider).value?.availableSeconds == 120,
    );

    expect(api.authorizedCalls, ['access-1', 'access-2']);
    shown.close();
  });

  test(
    'an answer is shown while it stands, and not while another is waited for',
    () {
      const some = Quota(availableSeconds: 5400, frozenSeconds: 0);

      expect(shownSeconds(const AsyncData(some)), 5400);
      expect(shownSeconds(const AsyncLoading()), isNull);
      expect(
        shownSeconds(
          AsyncError<Quota>(const AppFailure('network'), StackTrace.empty),
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'a call spends calling time, so it is asked for again once one ends',
    (tester) async {
      // Broadcast, so that closing it does not wait for a listener that may never come.
      final calls = StreamController<CallSnapshot>.broadcast();
      addTearDown(calls.close);
      final api = FakeHostedApi();
      final fixture = Fixture(hosted: api, callEvents: calls.stream);
      await fixture.open();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await fixture.close();
      });
      final container = fixture.container;
      final shown = container.listen(quotaProvider, (_, _) {});
      await settle(tester, () => container.read(quotaProvider).value != null);

      calls.add(
        const CallSnapshot(phase: CallPhase.connected, character: companion),
      );
      await tester.pump();
      // The call itself is not a reason to ask.
      expect(api.authorizedCalls, ['access-1']);

      api.balance = const Quota(availableSeconds: 120, frozenSeconds: 0);
      calls.add(const CallSnapshot());
      await settle(
        tester,
        () => container.read(quotaProvider).value?.availableSeconds == 120,
      );

      expect(api.authorizedCalls, ['access-1', 'access-1']);
      shown.close();
    },
  );
}
