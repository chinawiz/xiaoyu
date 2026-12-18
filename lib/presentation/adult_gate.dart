import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/runtime.dart' as runtime;

/// Whether this device has the adult confirmation (SAFE-04) on record. It is
/// read before the first frame, like the language, so the gate never appears
/// after the pages have already shown. Tests hand in their own.
final storedAdultConfirmationProvider = Provider<bool>((_) => false);

/// The adult confirmation as it stands on this device right now. Confirming
/// writes the record to the device's own storage: the gate is asked once per
/// device (per registration, after an account deletion wipes the record) and
/// never again on every restart.
final adultGateProvider = NotifierProvider<AdultGate, bool>(AdultGate.new);

class AdultGate extends Notifier<bool> {
  @override
  bool build() => ref.watch(storedAdultConfirmationProvider);

  /// Records the 18+ acknowledgement and lifts the gate for good on this
  /// device. There is no way past the gate without it (SAFE-04: 确认入口不可
  /// 跳过) — the other exits are the sign-in page and closing the app.
  Future<void> confirm() async {
    if (state) return;
    state = true;
    await ref
        .read(runtime.runtimeProvider)
        .local
        .setSetting('adultConfirmed', '1');
  }
}
