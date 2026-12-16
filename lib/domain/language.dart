/// Which language the interface is shown in. It is kept on the device, not with the
/// account, and says nothing about the languages a character speaks.
enum LanguagePreference {
  zh,
  en,

  /// Whatever the device is set to, among the languages there are words for.
  system;

  /// How this choice is kept on the device.
  String get stored => name;

  /// The choice as it was kept. None at all, which is how a first launch looks, and
  /// none this version cannot read are both Simplified Chinese.
  static LanguagePreference fromStored(String? value) => values.firstWhere(
    (choice) => choice.name == value,
    orElse: () => LanguagePreference.zh,
  );
}

/// The language to show the interface in, as a language code: `zh` or `en`.
///
/// `device` is what the device asks for, best first, as language tags. Only following
/// the system looks at it.
String resolveLanguage(LanguagePreference preference, Iterable<String> device) {
  if (preference != LanguagePreference.system) return preference.name;
  for (final tag in device) {
    final language = tag.split(RegExp('[-_]')).first.toLowerCase();
    if (language == 'zh') return 'zh';
    if (language == 'en') return 'en';
  }
  return 'en';
}
