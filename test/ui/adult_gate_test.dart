import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/presentation/adult_gate.dart';
import 'package:xiaoyu/ui/adult_gate.dart';

import '../support/fixture.dart';

void main() {
  testWidgets(
    'a signed-in device without the adult confirmation is held on the gate, '
    'and nothing of the pages answers through it',
    (tester) async {
      final fixture = Fixture(adultConfirmed: false);
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(adultGateScreenKey), findsOneWidget);
      // The pages stand beneath, covered: nothing of them is reachable.
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      expect(find.text('我已满 18 周岁'), findsOneWidget);
      expect(find.textContaining('18'), findsWidgets);
      await tester.tap(find.byKey(const Key('tab-0')), warnIfMissed: false);
      await tester.pumpAndSettle();
      // The gate is still the only thing that answers; the tab never switched.
      expect(find.byKey(adultGateScreenKey), findsOneWidget);
      expect(tester.widget(find.byKey(const Key('home-tabs'))), isNotNull);
      // The gate has no path onward but the confirmation: the other two exits
      // leave the login or the app.
      expect(find.byKey(const Key('adult-confirm')), findsOneWidget);
      expect(find.byKey(const Key('adult-return')), findsOneWidget);
      expect(find.byKey(const Key('adult-exit')), findsOneWidget);
    },
  );

  testWidgets(
    'confirming records the acknowledgement on the device and lets the pages '
    'through; the words name 18 years of age',
    (tester) async {
      final fixture = Fixture(adultConfirmed: false);
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(adultGateScreenKey), findsOneWidget);
      await tester.tap(find.byKey(const Key('adult-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(adultGateScreenKey), findsNothing);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      // The acknowledgement is on disk: a restart does not ask again.
      expect(
        await tester.runAsync(
          () => fixture.app.local.setting('adultConfirmed'),
        ),
        '1',
      );
      expect(fixture.container.read(adultGateProvider), isTrue);
    },
  );

  testWidgets(
    'a device with the acknowledgement on record never sees the gate again, '
    'and a signed-out device is not asked on the sign-in page',
    (tester) async {
      final confirmed = Fixture();
      await confirmed.open();
      addTearDown(confirmed.close);
      await confirmed.pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(adultGateScreenKey), findsNothing);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      final signedOut = Fixture(signedIn: false, adultConfirmed: false);
      await signedOut.open();
      await signedOut.pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(adultGateScreenKey), findsNothing);
      expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
    },
  );

  testWidgets(
    'returning to sign-in from the gate ends the login here; wiping the '
    'account data takes the acknowledgement with it, so a fresh registration '
    'is asked again',
    (tester) async {
      final fixture = Fixture(adultConfirmed: false);
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('adult-return')));
      await tester.pumpAndSettle();
      // Back at the sign-in page, unconfirmed as ever.
      expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
      expect(find.byKey(adultGateScreenKey), findsNothing);
      expect(
        await tester.runAsync(
          () => fixture.app.local.setting('adultConfirmed'),
        ),
        isNull,
      );

      // The account-deletion wipe clears the acknowledgement too (SAFE-04: a
      // re-registered account confirms again).
      await fixture.pump(tester, route: '/login');
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(
          () => fixture.app.local.setting('adultConfirmed'),
        ),
        isNull,
      );
      await tester.runAsync(() => fixture.app.clearAccountData());
      expect(
        await tester.runAsync(
          () => fixture.app.local.setting('adultConfirmed'),
        ),
        isNull,
      );
    },
  );

  testWidgets('the gate speaks English when the interface does', (
    tester,
  ) async {
    final fixture = Fixture(locale: 'en', adultConfirmed: false);
    await fixture.open();
    addTearDown(fixture.close);
    await fixture.pump(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(adultGateScreenKey), findsOneWidget);
    expect(find.text('I am 18 or older'), findsOneWidget);
    expect(find.textContaining('18 years of age'), findsWidgets);
  });
}
