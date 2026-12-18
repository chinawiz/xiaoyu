import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/hosted_account.dart';
import '../domain/models.dart';
import '../presentation/account_providers.dart';
import '../presentation/quota.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// The signed-in account: who it is, how much calling time it has, the words
/// it goes by, and the two ways out — signing out on this device, and
/// deleting the account and its data for good.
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

  /// Deletes the account on the service (AUTH-10): the scope is named before
  /// the person confirms — characters, pictures and conversation content go
  /// at once, the call ledger stays only redacted. After the service has
  /// deleted, this device's mirrors are wiped and the login ends, and the
  /// router takes the app back to the sign-in page.
  Future<void> _deleteAccount() => guarded(context, () async {
    final s = context.s;
    if (!await confirm(
      context,
      s.deleteAccount,
      s.deleteAccountHint,
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    // Taken before the deletion: ending the login moves the router, and a
    // page left behind must not reach for its ref again.
    final erase = ref.read(accountDeletionProvider);
    await erase();
  });

  /// Opens the nickname sheet and saves what it returns, so the form's life
  /// stays inside the sheet and this page only sees the result.
  Future<void> _editNickname() => guarded(context, () async {
    final account = ref.read(accountStateProvider).account;
    if (!mounted) return;
    final nickname = await sheet<String>(
      context,
      _NicknameSheet(current: account?.nickname ?? ''),
    );
    if (nickname == null || !mounted) return;
    await ref.read(accountSessionProvider).updateNickname(nickname);
    if (mounted) notice(context, context.s.nicknameSaved);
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
          gap(16),
          AppSurface(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const Key('account-nickname'),
              leading: const Icon(Icons.badge_outlined, size: 22),
              title: Text(context.s.nickname),
              subtitle: account?.nickname == null
                  ? null
                  : Text(account!.nickname!),
              trailing: const Icon(Icons.chevron_right),
              onTap: _editNickname,
            ),
          ),
          gap(12),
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
          gap(12),
          AppButton(
            key: const Key('account-delete'),
            destructive: true,
            onPressed: _deleteAccount,
            child: Text(context.s.deleteAccount),
          ),
        ],
      ),
    );
  }
}

/// How much calling time the account has, and the way in to the movements
/// behind it. Only this row changes while it is asked.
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
      key: const Key('account-quota'),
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
      trailing: quota is AsyncError
          ? const Icon(Icons.chevron_right)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?value,
                if (quota is! AsyncData)
                  const SizedBox(width: 20, height: 20, child: AppLoading()),
                const Icon(Icons.chevron_right),
              ],
            ),
      onTap: () => unawaited(context.push('/usage')),
    );
  }
}

/// The nickname form. Saves nothing itself: it answers the text it was given,
/// and the page sends it to the service.
class _NicknameSheet extends StatefulWidget {
  const _NicknameSheet({required this.current});
  final String current;

  @override
  State<_NicknameSheet> createState() => _NicknameSheetState();
}

class _NicknameSheetState extends State<_NicknameSheet> {
  late final controller = TextEditingController(text: widget.current);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.editNickname,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        gap(16),
        TextField(
          key: const Key('nickname-input'),
          controller: controller,
          autofocus: true,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: s.nickname,
            helperText: s.nicknameHint,
          ),
        ),
        gap(16),
        AppButton(
          key: const Key('nickname-save'),
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(s.save),
        ),
      ],
    );
  }
}
