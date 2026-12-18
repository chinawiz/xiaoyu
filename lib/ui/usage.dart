import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/hosted_ports.dart';
import '../domain/models.dart';
import '../presentation/quota.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// The account's calling time and the movements behind it (PRD §4 额度与用量,
/// §5 额度与用量页): the balance the account page also shows, the service's
/// ledger one page at a time, and the purchase entrance only when the
/// service's switch says the store is open.
class UsageScreen extends ConsumerWidget {
  const UsageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final seconds = shownSeconds(ref.watch(quotaProvider));
    return AppPage(
      title: s.usageTitle,
      body: PageBody(
        children: [
          AppSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.quotaTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: XiaoyuDesign.muted,
                  ),
                ),
                gap(6),
                Text(
                  key: const Key('usage-balance'),
                  // Nothing stands in for a number the service did not give.
                  seconds == null
                      ? '—'
                      : s.remainingMinutes(minutesShown(seconds)),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
          ),
          // The entrance exists only while the service's switch is on. A
          // config that has not answered yet keeps it hidden as well: buying
          // is never offered on a guess (PRD §4, P1: 购买入口由服务端开关控制).
          ref
              .watch(appConfigProvider)
              .when(
                data: (config) => config.purchaseEnabled
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: AppEntry(
                          key: const Key('usage-purchase'),
                          label: s.purchase,
                          leading: const Icon(Icons.add_card_outlined),
                          onTap: () => notice(context, s.comingSoon),
                        ),
                      )
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
          gap(24),
          _SectionHeading(s.usageEntries),
          gap(8),
          ref
              .watch(quotaEntriesProvider)
              .when(
                loading: () => const Center(child: AppLoading()),
                error: (error, _) => Center(
                  child: Text(
                    s.error(
                      error is AppFailure && error.code != 'network'
                          ? error.code
                          : 'network',
                    ),
                  ),
                ),
                data: (view) => Column(
                  children: [
                    if (view.entries.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          s.noQuotaEntries,
                          style: const TextStyle(color: XiaoyuDesign.muted),
                        ),
                      ),
                    for (final entry in view.entries) _EntryTile(entry),
                    if (view.canLoadOlder)
                      ListTile(
                        key: const Key('usage-load-older'),
                        contentPadding: EdgeInsets.zero,
                        title: Center(
                          child: Text(
                            s.quotaLoadOlder,
                            style: const TextStyle(
                              fontSize: 13,
                              color: XiaoyuDesign.muted,
                            ),
                          ),
                        ),
                        onTap: () => unawaited(
                          guarded(
                            context,
                            ref.read(quotaEntriesProvider.notifier).loadOlder,
                          ),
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.titleLarge);
}

/// One movement of the ledger: what it was, how much it moved, and the balance
/// the service held afterwards. The words are the interface's, never the raw
/// kind word.
class _EntryTile extends StatelessWidget {
  const _EntryTile(this.entry);
  final QuotaEntry entry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final gaining = entry.deltaSeconds >= 0;
    final minutes = minutesShown(entry.deltaSeconds.abs());
    return ListTile(
      key: Key('quota-entry-${entry.id}'),
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Icon(
        gaining ? Icons.south_west : Icons.north_east,
        size: 20,
        color: gaining ? const Color(0xFF35D39A) : Colors.redAccent,
      ),
      title: Text(
        s.quotaKind(entry.kind),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${DateFormat.yMd(Localizations.localeOf(context).toString()).add_Hm().format(entry.createdAt.toLocal())}'
        ' · ${s.quotaBalanceAfter(minutesShown(entry.balanceAfterSeconds))}',
        style: const TextStyle(fontSize: 12, color: XiaoyuDesign.muted),
      ),
      trailing: Text(
        gaining ? s.quotaDeltaGain(minutes) : s.quotaDeltaSpend(minutes),
        style: TextStyle(
          fontSize: 14,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: gaining ? const Color(0xFF35D39A) : Colors.redAccent,
        ),
      ),
    );
  }
}
