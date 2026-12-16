import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/runtime.dart' as runtime;
import '../application/update_gate.dart';
import 'account_providers.dart';

export '../application/update_gate.dart' show UpdateGateState;
export '../domain/version_gate.dart' show UpdateVerdict;

/// What the interface does about this build's version: the state of the
/// runtime's gate as it stands now, then every change to it.
final updateGateProvider =
    NotifierProvider<UpdateGateNotifier, UpdateGateState>(
      UpdateGateNotifier.new,
    );

class UpdateGateNotifier extends Notifier<UpdateGateState> {
  @override
  UpdateGateState build() {
    final gate = ref.watch(runtime.runtimeProvider).update;
    final listening = gate.changes.listen((next) => state = next);
    ref.onDispose(listening.cancel);

    // The config speaks for an account, so the build is judged when a login
    // is open, and judged again for whoever signs in next. With no login
    // there is nothing to gate: whatever the last account's config demanded
    // is cleared.
    ref.listen(accountStateProvider.select((state) => state.account?.id), (
      _,
      accountId,
    ) {
      if (accountId == null) {
        gate.reset();
      } else {
        unawaited(gate.refresh());
      }
    }, fireImmediately: true);
    return gate.state;
  }

  /// Closes the suggestion a page is showing.
  void dismissSuggestion() =>
      ref.read(runtime.runtimeProvider).update.dismiss();

  /// Asks the service for its config again, as a blocked page's check does.
  Future<void> recheck() => ref.read(runtime.runtimeProvider).update.refresh();
}
