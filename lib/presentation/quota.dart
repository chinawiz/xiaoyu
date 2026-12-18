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

/// The service's rules and switches (GET /v1/config) for whoever is signed in:
/// the usage page reads the purchase switch from it. The update gate holds its
/// own copy for the version verdicts; this one is for the pages.
final appConfigProvider = FutureProvider<AppConfig>((ref) {
  final accountId = ref.watch(
    accountStateProvider.select((state) => state.account?.id),
  );
  if (accountId == null) throw const AppFailure('unauthorized');
  return ref
      .read(accountSessionProvider)
      .authorized(ref.read(runtime.runtimeProvider).hosted.config);
});

/// What the usage page shows: the entries loaded so far and whether an older
/// page exists to ask for.
class QuotaEntriesView {
  const QuotaEntriesView({required this.entries, required this.canLoadOlder});
  final List<QuotaEntry> entries;
  final bool canLoadOlder;
}

/// How many quota entries one page asks of the service (its own default).
const _quotaEntriesPageSize = 20;

/// The account's quota movements, newest first, one page of the service's
/// answer at a time (GET /v1/quota/entries). It follows the acting account the
/// way the balance does: a login change re-reads the first page.
final quotaEntriesProvider =
    AsyncNotifierProvider<QuotaEntriesController, QuotaEntriesView>(
      QuotaEntriesController.new,
    );

class QuotaEntriesController extends AsyncNotifier<QuotaEntriesView> {
  String? _cursor;
  bool _exhausted = false;

  @override
  Future<QuotaEntriesView> build() async {
    // A login change is a different account with a different ledger.
    ref.watch(runtime.hostedAccountIdProvider);
    _cursor = null;
    _exhausted = false;
    final app = ref.watch(runtime.runtimeProvider);
    final page = await app.account.authorized(
      (token) => app.hosted.quotaEntries(token, limit: _quotaEntriesPageSize),
    );
    _cursor = page.nextCursor;
    _exhausted = page.nextCursor == null;
    return QuotaEntriesView(
      entries: page.entries,
      canLoadOlder: page.nextCursor != null,
    );
  }

  /// Fetches the next, older page and appends it. A page that cannot be
  /// reached leaves the list as it is; trying again asks again.
  Future<void> loadOlder() async {
    if (_exhausted || _cursor == null) return;
    final cursor = _cursor;
    _cursor = null;
    final current =
        state.value ?? const QuotaEntriesView(entries: [], canLoadOlder: false);
    final app = ref.read(runtime.runtimeProvider);
    try {
      final page = await app.account.authorized(
        (token) => app.hosted.quotaEntries(
          token,
          before: cursor,
          limit: _quotaEntriesPageSize,
        ),
      );
      _cursor = page.nextCursor;
      _exhausted = page.nextCursor == null;
      state = AsyncData(
        QuotaEntriesView(
          entries: [...current.entries, ...page.entries],
          canLoadOlder: page.nextCursor != null,
        ),
      );
    } on Object {
      // The cursor stays where it was: the next try asks for the same page.
      _cursor = cursor;
      rethrow;
    }
  }
}

/// The calling time a page may show from [quota], or `null` when there is none to show:
/// nothing answered yet, nothing answered now, or an answer waited for after the account
/// changed. An answer asked for again by hand stays until the new one replaces it.
int? shownSeconds(AsyncValue<Quota> quota) => switch (quota) {
  AsyncData(:final value) => value.availableSeconds,
  _ => null,
};
