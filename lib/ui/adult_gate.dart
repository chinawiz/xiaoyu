import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/account_providers.dart';
import '../presentation/adult_gate.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// The screen a signed-in device without the adult confirmation is held on
/// (SAFE-04).
const adultGateScreenKey = Key('adult-gate-screen');

/// Stands between the sign-in and the pages until the 18+ acknowledgement is
/// on record: after signing in, before anything else, and again on every
/// launch that starts without the record. Whoever is signed out is not asked
/// — the confirmation belongs to the journey after the login (PRD §6.1).
class AdultGateOverlay extends ConsumerWidget {
  const AdultGateOverlay({super.key, required this.child});

  /// The app as the router has it. `null` when nothing is beneath, as during
  /// the first frame.
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = child ?? const SizedBox.shrink();
    final signedIn = ref.watch(
      accountStateProvider.select((state) => state.signedIn),
    );
    if (!signedIn || ref.watch(adultGateProvider)) return app;
    return Stack(
      fit: StackFit.expand,
      children: [
        app,
        // The pages beneath wait while the confirmation stands.
        const Positioned.fill(
          child: ColoredBox(color: Color(0x80000000), child: AbsorbPointer()),
        ),
        const AdultGateScreen(),
      ],
    );
  }
}

/// Holds the pages until the account confirms being of age. One confirmation
/// control; the only other ways out are the sign-in page and the app itself —
/// there is no skip (SAFE-04). A functional gate page, so plain Flutter
/// surfaces carry it (2026-11-11 component decision).
class AdultGateScreen extends ConsumerWidget {
  const AdultGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    return Scaffold(
      key: adultGateScreenKey,
      backgroundColor: XiaoyuDesign.canvas,
      body: SafeArea(
        // Large text must not push the confirmation out of reach.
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
                        s.adultGateTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      gap(12),
                      Text(
                        s.adultGateBody,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      gap(24),
                      AppButton(
                        key: const Key('adult-confirm'),
                        primary: true,
                        onPressed: () => unawaited(
                          guarded(
                            context,
                            ref.read(adultGateProvider.notifier).confirm,
                          ),
                        ),
                        child: Text(s.adultGateConfirm),
                      ),
                      gap(8),
                      TextButton(
                        key: const Key('adult-return'),
                        onPressed: () => unawaited(
                          guarded(
                            context,
                            ref.read(accountSessionProvider).signOut,
                          ),
                        ),
                        child: Text(s.adultGateReturn),
                      ),
                      TextButton(
                        key: const Key('adult-exit'),
                        onPressed: () => unawaited(SystemNavigator.pop()),
                        child: Text(s.adultGateExit),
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
