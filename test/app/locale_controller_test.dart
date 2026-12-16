import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:xiaoyu/app/locale_controller.dart';
import 'package:xiaoyu/domain/language.dart';

import '../support/fixture.dart';

Future<void> closeWith(Fixture fixture, WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await fixture.close();
}

void main() {
  testWidgets('the interface starts in Simplified Chinese and every choice is kept for this '
      'device', (tester) async {
    final fixture = Fixture();
    await fixture.open();
    addTearDown(() => closeWith(fixture, tester));
    final container = fixture.container;
    final controller = container.read(localeControllerProvider.notifier);

    expect(container.read(localeControllerProvider), LanguagePreference.zh);
    expect(await fixture.app.local.setting('language'), isNull);

    for (final choice in [
      LanguagePreference.en,
      LanguagePreference.system,
      LanguagePreference.zh,
    ]) {
      await controller.select(choice);
      expect(container.read(localeControllerProvider), choice);
      expect(await fixture.app.local.setting('language'), choice.stored);
    }
  });

  testWidgets('what the device kept is what the next launch starts with', (
    tester,
  ) async {
    final fixture = Fixture();
    await fixture.open();
    addTearDown(() => closeWith(fixture, tester));

    expect(await fixture.app.storedLanguage(), LanguagePreference.zh);
    await fixture.app.local.setSetting('language', 'en');
    expect(await fixture.app.storedLanguage(), LanguagePreference.en);
  });
}
