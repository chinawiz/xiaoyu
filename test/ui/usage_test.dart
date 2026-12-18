import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Key, Scrollable, SizedBox, Text;
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/ui/usage.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';

/// The usage page over a fake the test shapes before the first frame: the page
/// asks for the balance, the switches and the first ledger page right away, so
/// whatever it should find has to be in place before it builds.
Future<(Fixture, FakeHostedApi)> pumpUsage(
  WidgetTester tester,
  FakeHostedApi hosted,
) async {
  final fixture = Fixture(hosted: hosted);
  await fixture.open();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await fixture.close();
  });
  await tester.pumpWidget(fixture.widget(page: const UsageScreen()));
  for (var frames = 0; frames < 5; frames++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return (fixture, hosted);
}

QuotaEntry entry(
  int id, {
  required int delta,
  required int balanceAfter,
  String kind = 'grant',
  String? callId,
}) => QuotaEntry(
  id: id,
  deltaSeconds: delta,
  balanceAfterSeconds: balanceAfter,
  kind: kind,
  createdAt: DateTime.utc(2026, 1, 1, 12, id),
  callId: callId,
);

void main() {
  testWidgets('the usage page shows the balance the service holds', (
    tester,
  ) async {
    final hosted = FakeHostedApi()
      ..balance = const Quota(availableSeconds: 1234, frozenSeconds: 0);
    await pumpUsage(tester, hosted);

    // 1234 seconds read as 20.5 minutes, whole and a tenth, never rounded up
    // into time the account does not have.
    final balance = tester.widget<Text>(find.byKey(const Key('usage-balance')));
    expect(balance.data, contains('20.5'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the purchase entrance stays hidden while the service keeps the store shut',
    (tester) async {
      await pumpUsage(tester, FakeHostedApi());

      expect(find.byKey(const Key('usage-purchase')), findsNothing);
      expect(find.text('充值购买'), findsNothing);
    },
  );

  testWidgets('the purchase entrance appears only when the switch is on', (
    tester,
  ) async {
    final hosted = FakeHostedApi()
      ..configAnswer = const AppConfig(
        minVersion: '0.0.0',
        forceUpdateVersion: '0.0.0',
        purchaseEnabled: true,
        textChat: true,
        voiceSwitchInCall: true,
        maxCallSeconds: 3600,
        minBalanceSeconds: 60,
        maxCharacters: 5,
      );
    await pumpUsage(tester, hosted);

    expect(find.byKey(const Key('usage-purchase')), findsOneWidget);
  });

  testWidgets('the ledger names each movement in the interface words, not the '
      'service ones', (tester) async {
    final hosted = FakeHostedApi()
      ..quotaEntryScript = [
        entry(1, delta: 600, balanceAfter: 600),
        entry(2, delta: -30, balanceAfter: 570, kind: 'settle', callId: 'c-1'),
      ];
    await pumpUsage(tester, hosted);

    expect(find.byKey(const Key('quota-entry-1')), findsOneWidget);
    expect(find.byKey(const Key('quota-entry-2')), findsOneWidget);
    expect(find.text('发放'), findsOneWidget);
    expect(find.text('通话结算'), findsOneWidget);
    // 600 seconds read as 10 minutes, 30 as half of one.
    expect(find.text('+10 分钟'), findsOneWidget);
    expect(find.text('−0.5 分钟'), findsOneWidget);
    expect(find.textContaining('变动后余 10 分钟'), findsOneWidget);
    expect(find.text('充值购买'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty ledger says so instead of showing nothing at all', (
    tester,
  ) async {
    await pumpUsage(tester, FakeHostedApi());

    expect(find.text('还没有额度变动'), findsOneWidget);
  });

  testWidgets(
    'an older page appends behind the first, and the control goes away when '
    'the ledger is exhausted',
    (tester) async {
      final hosted = FakeHostedApi()
        ..quotaEntryScript = [
          for (var id = 1; id <= 21; id++)
            entry(id, delta: -30, balanceAfter: 600 - id * 30, kind: 'settle'),
        ];
      final (_, seen) = await pumpUsage(tester, hosted);

      // The first page holds the twenty newest movements; one older remains.
      await tester.scrollUntilVisible(
        find.byKey(const Key('usage-load-older')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      // The list must be at rest before the tap: a tap during the scroll's
      // ballistic phase lands on the scrollable's IgnorePointer.
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('usage-load-older')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quota-entry-21')), findsOneWidget);
      expect(find.byKey(const Key('usage-load-older')), findsNothing);
      // Whatever priming the page does, exactly one request went out for the
      // OLDER page, and it resumed right after the first page's last entry.
      final olderPages = seen.quotaEntriesRequests
          .where(((request) => request.$1 != null))
          .toList();
      expect(olderPages, hasLength(1));
      expect(olderPages.single, ('20', 20));
    },
  );
}
