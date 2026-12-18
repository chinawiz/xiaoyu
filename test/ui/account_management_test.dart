import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox, ValueKey;
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/presentation/account_providers.dart'
    show accountStateProvider;
import 'package:xiaoyu/ui/account_management.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

/// The account page on its own, signed in as [account], with the page settled.
Future<Fixture> openAccount(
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
  await tester.pumpWidget(
    fixture.widget(page: const AccountManagementScreen()),
  );
  // A few frames: the page asks the service, and a fake answers at once.
  for (var frames = 0; frames < 5; frames++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return fixture;
}

void main() {
  testWidgets(
    'the account page names the account, with its address under a nickname',
    (tester) async {
      await openAccount(
        tester,
        account: const Account(
          id: 'user-1',
          email: 'ada@example.com',
          nickname: '岛屿来信',
        ),
      );

      // The page names the account twice by choice: once as the page title
      // and once in the nickname row it can be edited through.
      expect(find.text('岛屿来信'), findsNWidgets(2));
      expect(find.text('ada@example.com'), findsOneWidget);
      expect(find.byKey(const Key('account-nickname')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the account page shows only the address until there is a nickname',
    (tester) async {
      await openAccount(tester);

      expect(find.text('ada@example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the account page shows the remaining calling time in minutes', (
    tester,
  ) async {
    final api = FakeHostedApi()
      ..balance = const Quota(availableSeconds: 5400, frozenSeconds: 60);
    await openAccount(tester, hosted: api);

    expect(find.text('剩余额度'), findsOneWidget);
    expect(find.text('90 分钟'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the account page says the calling time is granted, not bought', (
    tester,
  ) async {
    await openAccount(tester);

    expect(find.text('通话额度由运营发放，当前不开放购买。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'when the service cannot say, the page says so and shows no number',
    (tester) async {
      final api = FakeHostedApi()
        ..authorizedFailures.add(const AppFailure('network'));
      await openAccount(tester, hosted: api);

      expect(find.text('网络连接不上，请检查网络后重试。'), findsOneWidget);
      expect(find.byKey(const Key('account-quota-value')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('signing out is asked about first, and leaves only this device', (
    tester,
  ) async {
    final api = FakeHostedApi();
    await openAccount(tester, hosted: api);

    await tester.tap(find.byKey(const Key('account-sign-out')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('只退出这台设备，其他设备上的登录不受影响。'), findsOneWidget);

    // Keeping the login is one tap, and changes nothing.
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(api.signOutCalls, isEmpty);

    await tester.tap(find.byKey(const Key('account-sign-out')).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-accept')));
    await tester.pumpAndSettle();

    expect(api.signOutCalls, [('session-1', 'access-1')]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opening the page asks again, and the old answer stays until the new one',
    (tester) async {
      final api = FakeHostedApi()
        ..balance = const Quota(availableSeconds: 5400, frozenSeconds: 0);
      final fixture = await openAccount(tester, hosted: api);
      expect(find.text('90 分钟'), findsOneWidget);
      expect(api.authorizedCalls, ['access-1']);

      // More was granted while the app was open, and the service takes a moment to say.
      api
        ..balance = const Quota(availableSeconds: 7200, frozenSeconds: 0)
        ..quotaGate = Completer<void>();
      await tester.pumpWidget(
        fixture.widget(
          page: const AccountManagementScreen(key: ValueKey('opened again')),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(api.authorizedCalls, ['access-1', 'access-1']);
      expect(find.text('90 分钟'), findsOneWidget);

      api.quotaGate!.complete();
      await tester.pump();
      await tester.pump();

      expect(find.text('120 分钟'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('signing out there brings the person back to the sign-in page', (
    tester,
  ) async {
    final api = FakeHostedApi();
    final fixture = Fixture(hosted: api);
    await fixture.open();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await fixture.close();
    });
    await fixture.pump(tester, route: '/account');
    await tester.pumpAndSettle();

    expect(find.text('账号管理'), findsOneWidget);
    await tester.tap(find.byKey(const Key('account-sign-out')).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-accept')));
    await tester.pumpAndSettle();

    expect(api.signOutCalls, [('session-1', 'access-1')]);
    expect(fixture.container.read(routerProvider).state.uri.path, '/login');
    expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting the account names the scope before it acts (AUTH-10)', (
    tester,
  ) async {
    final api = FakeHostedApi();
    await openAccount(tester, hosted: api);

    // The confirmation names what goes and what stays, before any call.
    await tester.tap(find.byKey(const Key('account-delete')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('角色、图片、对话内容立即删除'), findsOneWidget);
    expect(find.textContaining('通话流水脱敏后保留'), findsOneWidget);

    // Declining changes nothing.
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(api.deleteAccountCalls, isEmpty);

    // Confirming deletes on the service, then ends this device's login.
    await tester.tap(find.byKey(const Key('account-delete')).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-accept')));
    await tester.pumpAndSettle();

    expect(api.deleteAccountCalls, ['access-1']);
    expect(api.accountDeleted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the nickname sheet saves what it is given to the service', (
    tester,
  ) async {
    final api = FakeHostedApi();
    final fixture = await openAccount(tester, hosted: api);

    await tester.tap(find.byKey(const Key('account-nickname')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nickname-input')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('nickname-input')), '岛屿来信');
    await tester.tap(find.byKey(const Key('nickname-save')));
    await tester.pumpAndSettle();

    expect(api.updateAccountCalls, ['岛屿来信']);
    // The saved name is what the session now holds, and the page says it kept.
    expect(
      fixture.container.read(accountStateProvider).account?.nickname,
      '岛屿来信',
    );
    expect(find.text('昵称已更新'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
