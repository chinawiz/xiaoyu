import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/domain/hosted_ports.dart' show HostedApi;
import 'package:xiaoyu/domain/models.dart' show AppFailure;
import 'package:xiaoyu/presentation/account_providers.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

String path(Fixture fixture) =>
    fixture.container.read(routerProvider).state.uri.path;

/// The app as it comes up, on whatever page the login allows.
Future<Fixture> open(
  WidgetTester tester, {
  bool signedIn = true,
  HostedApi? hosted,
  DateTime Function()? now,
}) async {
  final fixture = Fixture(signedIn: signedIn, hosted: hosted, now: now);
  await fixture.open();
  addTearDown(fixture.close);
  await fixture.pump(tester);
  await tester.pumpAndSettle();
  return fixture;
}

void main() {
  testWidgets(
    'without a login the app opens on the sign-in page, and only the language '
    'can be opened',
    (tester) async {
      final fixture = await open(tester, signedIn: false);
      expect(path(fixture), '/login');

      final router = fixture.container.read(routerProvider);
      for (final route in [
        '/settings',
        '/history',
        '/account',
        '/edit/new',
        '/call',
      ]) {
        unawaited(router.push(route));
        await tester.pumpAndSettle();
        expect(path(fixture), '/login', reason: route);
      }

      unawaited(router.push('/language'));
      await tester.pumpAndSettle();
      expect(path(fixture), '/language');
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(path(fixture), '/login');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a kept login opens on the home page, and the sign-in page leads home',
    (tester) async {
      final fixture = await open(tester);
      expect(path(fixture), '/');
      expect(find.byKey(const Key('tab-0')).hitTestable(), findsOneWidget);

      final router = fixture.container.read(routerProvider);
      unawaited(router.push('/login'));
      await tester.pumpAndSettle();
      expect(path(fixture), '/');

      unawaited(router.push('/settings'));
      await tester.pumpAndSettle();
      expect(path(fixture), '/settings');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'when the login ends while another page is open, the app returns to the '
    'sign-in page at once',
    (tester) async {
      final fixture = await open(tester);
      final router = fixture.container.read(routerProvider);
      unawaited(router.push('/settings'));
      await tester.pumpAndSettle();
      expect(path(fixture), '/settings');

      await fixture.container.read(accountSessionProvider).signOut();
      await tester.pumpAndSettle();

      expect(path(fixture), '/login');
      expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
      // Nothing of the earlier pages is left behind it.
      expect(find.byKey(const Key('page-back')), findsNothing);
      expect(await fixture.app.loginStore.load(), isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a renewal the service refuses ends the login here and returns to the sign-in '
      'page', (tester) async {
    final api = FakeHostedApi()
      ..refreshFailure = const AppFailure('refreshRejected', status: 401);
    // Twenty minutes after this login was kept: its access token has run out.
    final fixture = await open(
      tester,
      hosted: api,
      now: () => DateTime.now().toUtc().add(const Duration(minutes: 20)),
    );
    // As the app opens, Me asks the service how much calling time the account has,
    // and so finds out.
    expect(path(fixture), '/login');
    expect(api.refreshCalls, ['refresh-1']);

    expect(path(fixture), '/login');
    expect(await fixture.app.loginStore.load(), isNull);
    expect(tester.takeException(), isNull);
  });
}
