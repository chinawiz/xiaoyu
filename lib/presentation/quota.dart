import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/runtime.dart' as runtime;
import '../domain/hosted_ports.dart';
import '../domain/models.dart';
import 'account_providers.dart';

/// How much calling time an account has, to be read as text: whole minutes, and
/// tenths when there are any. The service keeps seconds; they are its bookkeeping, and
/// are never rounded up into more than there is.
String minutesShown(int seconds) {
  final tenths = seconds ~/ 6;
  return tenths % 10 == 0
      ? '${tenths ~/ 10}'
      : '${tenths ~/ 10}.${tenths % 10}';
}

/// The signed-in account's remaining calling time, in seconds as the service counts
/// them.
///
/// It asks once for whoever is signed in, and again only for another account: nobody is
/// shown somebody else's balance. With nobody signed in it answers `unauthorized` without
/// asking. A call spends calling time, so it asks again once one ends; a page asks again
/// itself when it is opened.
final quotaProvider = FutureProvider<Quota>((ref) {
  final accountId = ref.watch(
    accountStateProvider.select((state) => state.account?.id),
  );
  if (accountId == null) throw const AppFailure('unauthorized');

  var inCall = ref.read(runtime.callProvider).value?.active ?? false;
  ref.listen(runtime.callProvider, (_, next) {
    final active = next.value?.active ?? false;
    if (inCall && !active) ref.invalidateSelf();
    inCall = active;
  });

  return ref
      .read(accountSessionProvider)
      .authorized(ref.read(runtime.runtimeProvider).hosted.quota);
});

/// The calling time a page may show from [quota], or `null` when there is none to show:
/// nothing answered yet, nothing answered now, or an answer waited for after the account
/// changed. An answer asked for again by hand stays until the new one replaces it.
int? shownSeconds(AsyncValue<Quota> quota) => switch (quota) {
  AsyncData(:final value) => value.availableSeconds,
  _ => null,
};
