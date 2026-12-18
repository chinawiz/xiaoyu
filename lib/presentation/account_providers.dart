import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/runtime.dart' as runtime;
import '../application/account_session.dart';

/// What to do about the login: asking for a code, signing in and out, and calls made for
/// whoever is signed in. Whoever first asks for it becomes its owner and disposes of it.
final accountSessionProvider = Provider<AccountSession>((ref) {
  final session = ref.watch(runtime.runtimeProvider).account;
  ref.onDispose(session.dispose);
  return session;
});

/// Deleting the account for good, end to end (AUTH-10): the service takes the
/// account and its data first, then this device's mirrors of it go. Pages ask
/// here; the layers behind it stay out of the pages.
final accountDeletionProvider = Provider<Future<void> Function()>((ref) {
  final session = ref.watch(accountSessionProvider);
  final app = ref.watch(runtime.runtimeProvider);
  return () async {
    await session.deleteAccount();
    await app.clearAccountData();
  };
});

/// What to show about the login: the state as the session has it now, then every change
/// to it. It is there as soon as it is asked for, and changes in the same moment the
/// login does.
final accountStateProvider =
    NotifierProvider<AccountStateNotifier, AccountState>(
      AccountStateNotifier.new,
    );

class AccountStateNotifier extends Notifier<AccountState> {
  @override
  AccountState build() {
    final session = ref.watch(accountSessionProvider);
    final listening = session.changes.listen((next) => state = next);
    ref.onDispose(listening.cancel);
    return session.state;
  }
}

/// Tells the router whenever the login changes, so that the app leaves pages that need
/// a login the moment there is none, and leaves the sign-in page the moment there is.
final loginChangesProvider = Provider<ChangeNotifier>((ref) {
  final session = ref.watch(accountSessionProvider);
  final changes = _LoginChanges();
  final listening = session.changes.listen((_) => changes.changed());
  ref.onDispose(() {
    unawaited(listening.cancel());
    changes.dispose();
  });
  return changes;
});

class _LoginChanges extends ChangeNotifier {
  void changed() => notifyListeners();
}
