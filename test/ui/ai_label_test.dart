import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/models.dart';

import '../support/fixture.dart';

void main() {
  testWidgets(
    'the character cards name their role as AI, on own and official cards '
    'alike, and the label answers for itself',
    (tester) async {
      final fixture = Fixture();
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      final badges = find.byKey(const Key('ai-badge'));
      // The own card carries the label, reachable at its own center: nothing
      // is stacked on top of it, and it shares no line with name or summary.
      expect(badges, findsOneWidget);
      expect(find.text('AI 虚拟角色'), findsOneWidget);
      expect(badges.hitTestable(), findsOneWidget);
      final badgeRect = tester.getRect(badges);
      final nameRect = tester.getRect(find.text('小遇').first);
      expect(badgeRect.bottom <= nameRect.top, isTrue);
      // The recommended roles are AI companions too; the home page says so on
      // their tiles.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      for (final id in ['official-offline-role-1', 'official-offline-role-2']) {
        expect(
          find.descendant(
            of: find.byKey(Key(id)),
            matching: find.text('AI 虚拟角色'),
          ),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the character label reads in English as well', (tester) async {
    final fixture = Fixture(locale: 'en');
    await fixture.open();
    addTearDown(fixture.close);
    await fixture.pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('AI virtual character'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('AI virtual character'), findsWidgets);
  });

  testWidgets(
    'the call page shows the AI label while connecting and in the call, kept '
    "in the top chrome away from the video's lower region",
    (tester) async {
      for (final phase in [CallPhase.creating, CallPhase.connected]) {
        final fixture = Fixture(phase: phase);
        await fixture.open();
        addTearDown(fixture.close);
        await fixture.pump(tester, route: '/call');
        await tester.pumpAndSettle();
        final badge = find.byKey(const Key('call-ai-badge'));
        expect(badge, findsOneWidget);
        expect(find.text('本角色由 AI 生成'), findsOneWidget);
        expect(badge.hitTestable(), findsOneWidget);
        if (phase == CallPhase.connected) {
          // The deep-synthesis mark is burned into the video's lower area by
          // the service; the client's own label keeps to the top band
          // (SAFE-07: 客户端渲染不叠加遮挡标识的元素).
          final height =
              (tester.view.physicalSize / tester.view.devicePixelRatio).height;
          final rect = tester.getRect(badge);
          expect(rect.top, lessThan(height * .4));
          expect(rect.bottom, lessThan(height * .45));
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets("the call page's AI label reads in English as well", (
    tester,
  ) async {
    final fixture = Fixture(locale: 'en', phase: CallPhase.connected);
    await fixture.open();
    addTearDown(fixture.close);
    await fixture.pump(tester, route: '/call');
    await tester.pumpAndSettle();
    expect(find.text('This character is AI-generated'), findsOneWidget);
  });
}
