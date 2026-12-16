import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/presentation/update_providers.dart';
import 'package:xiaoyu/ui/update_gate.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

AppConfig configOf({
  required String minVersion,
  required String forceUpdateVersion,
}) => AppConfig(
  minVersion: minVersion,
  forceUpdateVersion: forceUpdateVersion,
  purchaseEnabled: false,
  textChat: true,
  voiceSwitchInCall: true,
  maxCallSeconds: 3600,
  minBalanceSeconds: 60,
  maxCharacters: 5,
);

/// The app as it comes up, with the build's version and the service's config
/// in the test's hands.
Future<(Fixture, FakeHostedApi)> open(
  WidgetTester tester, {
  required AppConfig config,
}) async {
  final api = FakeHostedApi()..configAnswer = config;
  final fixture = Fixture(hosted: api, currentVersion: () async => '0.1.0');
  await fixture.open();
  addTearDown(fixture.close);
  await fixture.pump(tester);
  await tester.pumpAndSettle();
  return (fixture, api);
}

void main() {
  testWidgets(
    'a build below the forced version blocks every page, and a later check '
    'that lifts the demand unblocks it',
    (tester) async {
      final (fixture, api) = await open(
        tester,
        config: configOf(minVersion: '9.0.0', forceUpdateVersion: '10.0.0'),
      );
      expect(find.byKey(updateRequiredKey), findsOneWidget);
      expect(find.byKey(const Key('tab-0')), findsNothing);
      // The page names the version in use and the version the service needs.
      expect(find.textContaining('0.1.0'), findsWidgets);
      expect(find.textContaining('10.0.0'), findsWidgets);
      expect(
        fixture.container.read(updateGateProvider).requiresUpgrade,
        isTrue,
      );

      // Nothing of the blocked app is tappable through the screen.
      await tester.tap(find.byKey(updateRequiredKey), warnIfMissed: false);
      expect(find.byKey(const Key('tab-0')), findsNothing);

      // The service relaxes its demand; checking again clears the screen.
      api.configAnswer = configOf(
        minVersion: '0.0.0',
        forceUpdateVersion: '0.0.0',
      );
      await tester.tap(find.byKey(const Key('update-required-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(updateRequiredKey), findsNothing);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      expect(
        fixture.container.read(updateGateProvider).requiresUpgrade,
        isFalse,
      );
      expect(api.configCalls, hasLength(2));
    },
  );

  testWidgets(
    'a build below the minimum is asked to update over the page it may '
    'still use, once, and closing it keeps it closed',
    (tester) async {
      final (fixture, api) = await open(
        tester,
        config: configOf(minVersion: '9.0.0', forceUpdateVersion: '0.0.0'),
      );
      expect(find.byKey(updateSuggestedKey), findsOneWidget);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      expect(find.textContaining('0.1.0'), findsWidgets);
      expect(find.textContaining('9.0.0'), findsWidgets);
      expect(
        fixture.container.read(updateGateProvider).suggestsUpgrade,
        isTrue,
      );

      await tester.tap(find.byKey(const Key('update-suggested-dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(updateSuggestedKey), findsNothing);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      expect(
        fixture.container.read(updateGateProvider).suggestsUpgrade,
        isFalse,
      );

      // Another check answers the same suggestion; it stays closed this run.
      api.configAnswer = configOf(
        minVersion: '9.5.0',
        forceUpdateVersion: '0.0.0',
      );
      await tester.tap(find.byKey(const Key('tab-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(updateSuggestedKey), findsNothing);
      expect(api.configCalls, hasLength(1));
    },
  );

  testWidgets(
    'a config that restricts nobody shows neither screen nor dialog, and '
    'the config was still asked for once',
    (tester) async {
      final (fixture, api) = await open(
        tester,
        config: configOf(minVersion: '0.0.0', forceUpdateVersion: '0.0.0'),
      );
      expect(find.byKey(updateRequiredKey), findsNothing);
      expect(find.byKey(updateSuggestedKey), findsNothing);
      expect(find.byKey(const Key('tab-0')), findsOneWidget);
      expect(
        fixture.container.read(updateGateProvider).verdict,
        UpdateVerdict.none,
      );
      expect(api.configCalls, hasLength(1));
    },
  );
}
