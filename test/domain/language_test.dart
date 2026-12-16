import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/language.dart';

void main() {
  test(
    'the first launch is Simplified Chinese, and so is a choice this version '
    'cannot read',
    () {
      expect(LanguagePreference.fromStored(null), LanguagePreference.zh);
      expect(LanguagePreference.fromStored('nope'), LanguagePreference.zh);
      expect(LanguagePreference.fromStored(''), LanguagePreference.zh);
      for (final choice in LanguagePreference.values) {
        expect(LanguagePreference.fromStored(choice.stored), choice);
      }
    },
  );

  test('following the system takes the first Chinese or English, shows every '
      'Chinese as Simplified and falls back to English', () {
    String followed(List<String> device) =>
        resolveLanguage(LanguagePreference.system, device);
    expect(followed(['ja', 'zh-Hant-TW', 'en']), 'zh');
    expect(followed(['zh-Hans-CN']), 'zh');
    expect(followed(['en-GB', 'zh']), 'en');
    expect(followed(['fr', 'de']), 'en');
    expect(followed([]), 'en');
  });

  test('a manual choice does not look at the system', () {
    expect(resolveLanguage(LanguagePreference.zh, ['en', 'fr']), 'zh');
    expect(resolveLanguage(LanguagePreference.en, ['zh']), 'en');
  });
}
