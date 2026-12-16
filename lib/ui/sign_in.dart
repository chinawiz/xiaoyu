import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../application/account_session.dart' show codeResendInterval;
import '../domain/hosted_account.dart';
import '../domain/models.dart';
import '../presentation/account_providers.dart';
import '../presentation/clock.dart';
import 'core/design.dart';
import 'core/widgets.dart';

/// Where somebody signs in, or signs up, with a code the service mails to an invited
/// address. There is no password, and nothing here asks for a key of any kind.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController(), _code = TextEditingController();

  /// The address in the field as the service will see it, or `null` if it cannot be one.
  String? get _address {
    try {
      return normalizeEmail(_email.text);
    } on AppFailure {
      return null;
    }
  }

  /// When a code may be asked for again for the address in the field, or `null` when
  /// it may be asked for now. The session keeps the time per address, so going back to
  /// an address asked for earlier finds its minute still running.
  DateTime? get _readyAt {
    final address = _address;
    if (address == null) return null;
    final requestedAt = ref
        .read(accountSessionProvider)
        .codeRequestedAt(address);
    if (requestedAt == null) return null;
    final readyAt = requestedAt.add(codeResendInterval);
    return ref.read(clockProvider)().isBefore(readyAt) ? readyAt : null;
  }

  /// Asks the service for a code. Text that cannot be an address is refused here, in
  /// words, before anything is asked.
  Future<void> _sendCode() => guarded(context, () async {
    final email = normalizeEmail(_email.text);
    await ref.read(accountSessionProvider).requestCode(email);
    if (mounted) setState(() {});
  });

  /// Whether the sign-in button has an address and a six-digit code to work with.
  bool get _complete => _address != null && _code.text.length == 6;

  /// Signs in, or signs up: the service makes no difference. Where to go from there is
  /// the router's decision, taken when it hears that the login changed.
  Future<void> _submit() => guarded(context, () async {
    final email = normalizeEmail(_email.text);
    await ref.read(accountSessionProvider).signIn(email, _code.text);
  });

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  /// The code field and the button that asks for a code. Side by side where both fit;
  /// one under the other on a narrow screen or with large text.
  Widget _askForCode(BuildContext context) {
    final s = context.s;
    final readyAt = _readyAt;
    final field = AppField(
      key: const Key('sign-in-code'),
      controller: _code,
      label: s.code,
      hint: s.codeHint,
      keyboardType: TextInputType.number,
      oneTimeCode: true,
      maxLength: 6,
      onChanged: (_) => setState(() {}),
    );
    final ask = readyAt == null
        ? AppButton(
            key: const Key('sign-in-send'),
            onPressed: _sendCode,
            child: Text(s.sendCode),
          )
        : ResendCountdown(
            key: const Key('sign-in-countdown'),
            readyAt: readyAt,
            now: ref.read(clockProvider),
            onDone: () {
              if (mounted) setState(() {});
            },
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        final beside =
            constraints.maxWidth >= 360 &&
            MediaQuery.textScalerOf(context).scale(1) < 1.5;
        return beside
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 12),
                  ask,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [field, gap(12), ask],
              );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPage(
      body: PageBody(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appName,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      s.brandLine,
                      style: const TextStyle(
                        fontSize: 12,
                        color: XiaoyuDesign.muted,
                      ),
                    ),
                  ],
                ),
              ),
              // Reachable without a login, so the words can be right before this page
              // has to be read.
              AppIconButton(
                key: const Key('sign-in-language'),
                icon: const Icon(Icons.translate, size: 21),
                label: s.language,
                onPressed: () => context.push('/language'),
              ),
            ],
          ),
          gap(24),
          Text(
            s.signIn,
            key: const Key('sign-in-title'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          gap(16),
          AppField(
            key: const Key('sign-in-email'),
            controller: _email,
            label: s.email,
            hint: s.emailHint,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
          ),
          gap(12),
          _askForCode(context),
          if (_readyAt != null) ...[
            gap(12),
            // The service answers the same way whether or not it mailed anything, so
            // this cannot say more.
            Text(
              s.codeRequested,
              style: const TextStyle(color: XiaoyuDesign.muted),
            ),
          ],
          gap(16),
          Text(s.inviteOnly, style: const TextStyle(color: XiaoyuDesign.muted)),
          gap(8),
          Text(s.codeNotReceived, style: Theme.of(context).textTheme.bodySmall),
          gap(24),
          AppButton(
            key: const Key('sign-in-submit'),
            primary: true,
            onPressed: _complete ? _submit : null,
            child: Text(s.signIn),
          ),
        ],
      ),
    );
  }
}

/// Whole seconds left until `readyAt`, rounded up so that it never says nothing is
/// left while there still is.
int secondsLeft(DateTime readyAt, DateTime now) {
  final left = readyAt.difference(now);
  if (left <= Duration.zero) return 0;
  return (left.inMilliseconds + 999) ~/ 1000;
}

/// How long until another code may be asked for.
///
/// It reads the clock on every tick and every build rather than counting ticks, so a
/// tick that comes late, or not at all while the app is in the background, cannot let
/// it drift. Only this part of the page changes each second.
class ResendCountdown extends StatefulWidget {
  const ResendCountdown({
    super.key,
    required this.readyAt,
    required this.now,
    required this.onDone,
  });

  /// When asking becomes possible again.
  final DateTime readyAt;
  final DateTime Function() now;

  /// Called once the time is up.
  final VoidCallback onDone;
  @override
  State<ResendCountdown> createState() => _ResendCountdownState();
}

class _ResendCountdownState extends State<ResendCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (secondsLeft(widget.readyAt, widget.now()) == 0) {
      widget.onDone();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppButton(
    onPressed: null,
    child: Text(context.s.resendIn(secondsLeft(widget.readyAt, widget.now()))),
  );
}
