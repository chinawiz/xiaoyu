import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

/// The app open on its Me page, signed in as [account].
Future<Fixture> openMe(
  WidgetTester tester, {
  HostedApi? hosted,
  Account account = signedInAccount,
}) async {
  final fixture = Fixture(hosted: hosted, account: account);
  await fixture.open();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await fixture.close();
  });
  await fixture.pump(tester);
  await tester.tap(find.byKey(const Key('tab-1')).hitTestable());
  await tester.pumpAndSettle();
  return fixture;
}

void main() {
  testWidgets('Me is named after the account, by its nickname', (tester) async {
    await openMe(
      tester,
      account: const Account(
        id: 'user-1',
        email: 'ada@example.com',
        nickname: '岛屿来信',
      ),
    );

    expect(find.text('岛屿来信'), findsOneWidget);
    expect(find.text('本地个人资料'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Me is named after the account, by its address until it has a nickname',
    (tester) async {
      await openMe(tester);

      expect(find.text('ada@example.com'), findsOneWidget);
      expect(find.text('本地个人资料'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Me leads to the account from one entry under the name', (
    tester,
  ) async {
    final fixture = await openMe(tester);
    expect(find.text('账号管理'), findsOneWidget);

    await tester.tap(find.byKey(const Key('me-account')).hitTestable());
    await tester.pumpAndSettle();

    expect(fixture.container.read(routerProvider).state.uri.path, '/account');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Me tells how much calling time is left, in minutes', (
    tester,
  ) async {
    final api = FakeHostedApi()
      ..balance = const Quota(availableSeconds: 5400, frozenSeconds: 60);
    await openMe(tester, hosted: api);

    expect(find.text('剩余 90 分钟'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Me says nothing about calling time while there is no answer', (
    tester,
  ) async {
    // A new account has none yet, and the service cannot be reached at all.
    final api = FakeHostedApi()
      ..authorizedFailures.add(const AppFailure('network'));
    await openMe(tester, hosted: api);

    expect(find.byKey(const Key('me-account')), findsOneWidget);
    expect(find.textContaining('分钟'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a new account is shown as having no calling time, not a made-up number',
    (tester) async {
      await openMe(tester);

      expect(find.text('剩余 0 分钟'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
