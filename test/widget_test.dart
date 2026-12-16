import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/app/locale_controller.dart';
import 'package:xiaoyu/app/runtime.dart';
import 'package:xiaoyu/domain/language.dart';

import 'support/fixture.dart';

String homeTabLabel(WidgetTester tester) => tester
    .widget<Semantics>(find.byKey(const Key('tab-accessibility-0')))
    .properties
    .label!;

Future<void> choose(Fixture fixture, LanguagePreference preference) => fixture
    .container
    .read(localeControllerProvider.notifier)
    .select(preference);

void main() {
  for (final device in ['en', 'fr']) {
    testWidgets('a first launch is Simplified Chinese on a $device device', (
      tester,
    ) async {
      // Nothing kept on the device yet, which is how a first launch looks.
      final fixture = Fixture(
        locale: device,
        language: LanguagePreference.fromStored(null),
      );
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      expect(homeTabLabel(tester), '首页');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'choosing a language changes the words at once and nothing else',
    (tester) async {
      final fixture = Fixture(locale: 'en');
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      expect(homeTabLabel(tester), 'Home');
      final coordinator = fixture.container.read(runtimeProvider).calls;
      final router = fixture.container.read(routerProvider);

      await choose(fixture, LanguagePreference.zh);
      await tester.pump();

      expect(homeTabLabel(tester), '首页');
      expect(await fixture.app.local.setting('language'), 'zh');
      expect(
        identical(fixture.container.read(runtimeProvider).calls, coordinator),
        isTrue,
      );
      expect(identical(fixture.container.read(routerProvider), router), isTrue);
      expect(coordinator.snapshot.active, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    "following the system answers the device; a choice of one's own does not",
    (tester) async {
      final fixture = Fixture(
        locale: 'fr',
        language: LanguagePreference.system,
      );
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester);
      await tester.pumpAndSettle();
      // No French words: the fallback is English.
      expect(homeTabLabel(tester), 'Home');
      final coordinator = fixture.container.read(runtimeProvider).calls;

      tester.platformDispatcher.localesTestValue = [
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      ];
      await tester.pumpAndSettle();
      expect(homeTabLabel(tester), '首页');
      tester.platformDispatcher.localesTestValue = [const Locale('en')];
      await tester.pumpAndSettle();
      expect(homeTabLabel(tester), 'Home');

      await choose(fixture, LanguagePreference.zh);
      tester.platformDispatcher.localesTestValue = [const Locale('fr')];
      await tester.pumpAndSettle();
      expect(homeTabLabel(tester), '首页');
      expect(
        identical(fixture.container.read(runtimeProvider).calls, coordinator),
        isTrue,
      );
      expect(coordinator.snapshot.active, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'changing the language keeps what was typed and where the person is',
    (tester) async {
      final fixture = Fixture(locale: 'en');
      await fixture.open();
      addTearDown(fixture.close);
      await fixture.pump(tester, route: '/edit/fixture-character');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('character-name')), '未保存的名字');
      await tester.pump();

      await choose(fixture, LanguagePreference.zh);
      await tester.pumpAndSettle();

      final router = fixture.container.read(routerProvider);
      expect(router.state.uri.path, '/edit/fixture-character');
      expect(find.text('未保存的名字'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
