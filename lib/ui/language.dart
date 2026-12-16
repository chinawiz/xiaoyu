import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/locale_controller.dart';
import '../domain/language.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// Where the interface language is chosen. It can be reached without a login, so that
/// the words are right before anyone has to read the sign-in page.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final choice = ref.watch(localeControllerProvider);
    return AppPage(
      title: s.language,
      body: PageBody(
        children: [
          AppSurface(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                // Each language is named in itself, whatever the interface is in.
                for (final option in LanguagePreference.values)
                  ListTile(
                    key: Key('language-${option.name}'),
                    selected: option == choice,
                    leading: Icon(
                      option == choice
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 22,
                    ),
                    title: Text(s.languageName(option.name)),
                    // The choice is marked by shape as well as colour.
                    trailing: option == choice
                        ? const Icon(Icons.check, size: 22)
                        : null,
                    onTap: () => guarded(
                      context,
                      () => ref
                          .read(localeControllerProvider.notifier)
                          .select(option),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
