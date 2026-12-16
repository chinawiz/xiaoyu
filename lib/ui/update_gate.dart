import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/update_providers.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// The screen a build below the service's forced version is held on.
const updateRequiredKey = Key('update-required-screen');

/// The suggestion a build below the service's minimum is shown, over a page it
/// may still use.
const updateSuggestedKey = Key('update-suggested-dialog');

/// Stands between the pages and whatever the version gate demands: a build
/// below the forced version is held on a screen of its own, and a build below
/// the minimum is asked to update over the page it may still use. Anything the
/// gate does not demand reaches the pages untouched.
class UpdateGateOverlay extends ConsumerWidget {
  const UpdateGateOverlay({super.key, required this.child});

  /// The app as the router has it. `null` when nothing is beneath, as during
  /// the first frame.
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateGateProvider);
    if (state.requiresUpgrade) return const UpdateRequiredScreen();
    final app = child ?? const SizedBox.shrink();
    if (!state.suggestsUpgrade) return app;
    return Stack(
      fit: StackFit.expand,
      children: [
        app,
        // The page beneath waits while the suggestion stands.
        const Positioned.fill(
          child: ColoredBox(color: Color(0x80000000), child: AbsorbPointer()),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: ConfirmationPanel(
                key: updateSuggestedKey,
                title: context.s.updateSuggestedTitle,
                body: context.s.updateSuggestedBody(
                  state.currentVersion,
                  state.threshold,
                ),
                actions: [
                  TextButton(
                    key: const Key('update-suggested-dismiss'),
                    onPressed: () => ref
                        .read(updateGateProvider.notifier)
                        .dismissSuggestion(),
                    child: Text(context.s.updateDismiss),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Holds every business entry until a build the service accepts is in use.
/// The service's config carries no store to send this build to, so the page
/// names the two versions and offers to check again; nothing here invents a
/// download.
class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateGateProvider);
    return Scaffold(
      key: updateRequiredKey,
      backgroundColor: XiaoyuDesign.canvas,
      body: SafeArea(
        // Large text must not push the check out of reach.
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).vertical,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.s.updateRequiredTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      gap(12),
                      Text(
                        context.s.updateRequiredBody(
                          state.currentVersion,
                          state.threshold,
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      gap(20),
                      TextButton(
                        key: const Key('update-required-retry'),
                        onPressed: () =>
                            ref.read(updateGateProvider.notifier).recheck(),
                        child: Text(context.s.updateRecheck),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
