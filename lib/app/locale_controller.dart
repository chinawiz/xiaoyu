import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/language.dart';
import 'runtime.dart';

/// The language this device was last set to. It is read before the first frame is
/// drawn, so that the interface does not show in one language and then another.
final storedLanguageProvider = Provider<LanguagePreference>(
  (_) => LanguagePreference.zh,
);

/// The language the interface is shown in. Changing it changes nothing else: the
/// pages, what is typed into them and a call under way are as they were.
class LocaleController extends Notifier<LanguagePreference> {
  @override
  LanguagePreference build() => ref.watch(storedLanguageProvider);

  /// Shows the interface in `preference` from now on, and keeps the choice for the
  /// next launch.
  Future<void> select(LanguagePreference preference) async {
    state = preference;
    await ref
        .read(runtimeProvider)
        .local
        .setSetting('language', preference.stored);
  }
}

final localeControllerProvider =
    NotifierProvider<LocaleController, LanguagePreference>(
      LocaleController.new,
    );
