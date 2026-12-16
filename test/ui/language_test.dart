import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/domain/language.dart';

import '../support/fixture.dart';

ListTile option(WidgetTester tester, LanguagePreference choice) =>
    tester.widget<ListTile>(find.byKey(Key('language-${choice.name}')));

void main() {
  testWidgets(
    'the language page offers the three choices and names each language '
    'in itself',
    (tester) async {
      final fixture = Fixture();
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester, route: '/language');
      await tester.pumpAndSettle();

      expect(find.text('简体中文'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('跟随系统'), findsOneWidget);
      expect(option(tester, LanguagePreference.zh).selected, isTrue);
      expect(option(tester, LanguagePreference.en).selected, isFalse);
      expect(option(tester, LanguagePreference.system).selected, isFalse);
      // The choice is marked by more than its colour.
      expect(
        find.descendant(
          of: find.byKey(const Key('language-zh')),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('language-en')),
          matching: find.byIcon(Icons.check),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final (choice, saved, systemWords) in [
    (LanguagePreference.en, 'en', 'Follow system'),
    (LanguagePreference.system, 'system', '跟随系统'),
  ]) {
    testWidgets(
      'choosing ${choice.name} changes the words at once and keeps the '
      'choice',
      (tester) async {
        final fixture = Fixture();
        await fixture.open();
        addTearDown(fixture.close);
        await fixture.pump(tester, route: '/settings');
        await tester.pumpAndSettle();
        await tester.tap(find.text('语言'));
        await tester.pumpAndSettle();
        expect(
          fixture.container.read(routerProvider).state.uri.path,
          '/language',
        );

        await tester.tap(find.byKey(Key('language-${choice.name}')));
        await tester.pumpAndSettle();

        expect(find.text(systemWords), findsOneWidget);
        expect(find.text('简体中文'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(option(tester, choice).selected, isTrue);
        expect(await fixture.app.local.setting('language'), saved);
        // The page itself is still where it was, with its heading in the new words.
        expect(
          fixture.container.read(routerProvider).state.uri.path,
          '/language',
        );
        await tester.tap(find.byKey(const Key('page-back')));
        await tester.pumpAndSettle();
        expect(
          fixture.container.read(routerProvider).state.uri.path,
          '/settings',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
