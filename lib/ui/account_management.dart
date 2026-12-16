import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/hosted_account.dart';
import '../domain/models.dart';
import '../presentation/account_providers.dart';
import '../presentation/quota.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// The signed-in account: who it is, how much calling time it has, and the way out.
class AccountManagementScreen extends ConsumerStatefulWidget {
  const AccountManagementScreen({super.key});

  @override
  ConsumerState<AccountManagementScreen> createState() =>
      _AccountManagementState();
}

class _AccountManagementState extends ConsumerState<AccountManagementScreen> {
  @override
  void initState() {
    super.initState();
    // What was heard before may be out of date: a call spends calling time, and the
    // team grants more while the app is away. It is asked again once the page is up,
    // unless it is being asked already. The old answer stays until the new one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(quotaProvider).isLoading) {
        ref.invalidate(quotaProvider);
      }
    });
  }

  /// Ends the login on this device once the person has said so.
  Future<void> _signOut() => guarded(context, () async {
    final s = context.s;
    if (!await confirm(context, s.signOut, s.signOutHint, destructive: true)) {
      return;
    }
    if (!mounted) return;
    // Where to go from there is the router's decision, taken when it hears that the
    // login ended.
    await ref.read(accountSessionProvider).signOut();
  });

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountStateProvider).account;
    return AppPage(
      title: context.s.accountManagement,
      body: PageBody(
        children: [
          const Center(child: BrandAvatar()),
          gap(12),
          Text(
            // Behind the sign-in page there always is an account.
            account?.name ?? '',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          // The address only matters once the name is not it.
          if (account case Account(nickname: _?)) ...[
            gap(4),
            Text(
              account.email,
              textAlign: TextAlign.center,
              style: const TextStyle(color: XiaoyuDesign.muted),
            ),
          ],
          gap(28),
          AppSurface(padding: EdgeInsets.zero, child: const _QuotaRow()),
          // A new account has none, and nobody can buy any in this version.
          gap(12),
          Padding(
            // In line with the words inside the card above.
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              context.s.quotaNote,
              style: const TextStyle(color: XiaoyuDesign.muted),
            ),
          ),
          gap(32),
          AppButton(
            key: const Key('account-sign-out'),
            destructive: true,
            onPressed: _signOut,
            child: Text(context.s.signOut),
          ),
        ],
      ),
    );
  }
}

/// How much calling time the account has. Only this row changes while it is asked.
class _QuotaRow extends ConsumerWidget {
  const _QuotaRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quota = ref.watch(quotaProvider);
    final seconds = shownSeconds(quota);
    final s = context.s;
    // An answer asked for again stays in its place until the new one.
    final Widget? value = seconds == null
        ? null
        : Text(
            key: const Key('account-quota-value'),
            s.quotaMinutes(minutesShown(seconds)),
          );
    // With large text the number goes under the name instead of squeezing it.
    final under = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    return ListTile(
      leading: const Icon(Icons.schedule, size: 22),
      title: Text(s.quotaTitle),
      // Nothing stands in for a number the service did not give.
      subtitle: switch (quota) {
        AsyncError(:final error) => Text(
          key: const Key('account-quota-error'),
          s.error(error is AppFailure ? error.code : 'unknown'),
        ),
        _ when under => value,
        _ => null,
      },
      trailing: quota is AsyncError || under
          ? null
          : value ?? const SizedBox(width: 20, height: 20, child: AppLoading()),
    );
  }
}
