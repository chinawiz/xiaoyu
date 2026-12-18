import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/hosted_character.dart';
import '../domain/language.dart';
import '../domain/models.dart';
import '../presentation/account_providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../presentation/avatar_status_sync.dart';
import '../ui/screens.dart';
import '../ui/adult_gate.dart';
import '../ui/update_gate.dart';
import '../ui/account_management.dart';
import '../ui/usage.dart';
import '../ui/core/design.dart';
import '../ui/language.dart';
import '../ui/sign_in.dart';
import 'locale_controller.dart';
import 'route_guard.dart';
import 'runtime.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    redirect: (_, state) => guardPath(
      state.uri.path,
      signedIn: ref.read(accountSessionProvider).state.signedIn,
    ),
    // Look again at where the app may be whenever the login changes.
    refreshListenable: ref.watch(loginChangesProvider),
    routes: [
      GoRoute(path: '/', pageBuilder: (_, s) => _page(s, const HomeScreen())),
      GoRoute(
        path: '/account',
        pageBuilder: (_, s) => _page(s, const AccountManagementScreen()),
      ),
      GoRoute(
        path: '/usage',
        pageBuilder: (_, s) => _page(s, const UsageScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (_, s) => _page(s, const SettingsScreen()),
      ),
      GoRoute(
        path: '/language',
        pageBuilder: (_, s) => _page(s, const LanguageScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, s) => _page(s, const SignInScreen()),
      ),
      GoRoute(
        path: '/edit/:id',
        pageBuilder: (_, s) =>
            _page(s, EditorScreen(id: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/call',
        pageBuilder: (_, s) => _page(s, const CallScreen()),
      ),
      GoRoute(
        path: '/history',
        pageBuilder: (_, s) => _page(s, const HistoryScreen()),
      ),
      GoRoute(
        path: '/history/:id',
        pageBuilder: (_, s) =>
            _page(s, HistoryScreen(id: s.pathParameters['id'])),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

// Use the SDK page explicitly: go_router's automatic app detection uses
// material_ui, while Wenyan uses Flutter's MaterialApp. SDK transitions provide
// interactive iOS edge navigation and the Android platform transition.
MaterialPage<void> _page(GoRouterState state, Widget child) =>
    MaterialPage<void>(
      key: state.pageKey,
      name: state.uri.toString(),
      restorationId: state.pageKey.value,
      child: child,
    );

/// The words to show while the interface follows the device.
Locale followDevice(List<Locale>? locales) => Locale(
  resolveLanguage(LanguagePreference.system, [
    for (final locale in locales ?? const <Locale>[]) locale.toLanguageTag(),
  ]),
);

class XiaoyuApp extends ConsumerStatefulWidget {
  const XiaoyuApp({super.key});
  @override
  ConsumerState<XiaoyuApp> createState() => _XiaoyuAppState();
}

class _XiaoyuAppState extends ConsumerState<XiaoyuApp>
    with WidgetsBindingObserver {
  late final Future<void> Function(bool) _toggleScreenAwake;
  late final StreamSubscription<CallSnapshot> _callSubscription;
  late final AvatarStatusSync _avatarSync;
  late final ProviderSubscription<AsyncValue<List<HostedCharacter>>>
  _avatarSubscription;
  late final GoRouter _router;
  Future<void> _screenOperation = Future.value();
  bool? _screenAwake;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _toggleScreenAwake = ref.read(screenAwakeProvider);
    // Owns the hosted catalog pulls for as long as the app runs: the character
    // list and the voice catalog follow the login (CHAR-05, VOICE-01).
    ref.read(hostedCatalogSyncProvider);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground =
        lifecycle != AppLifecycleState.hidden &&
        lifecycle != AppLifecycleState.paused &&
        lifecycle != AppLifecycleState.detached;
    _callSubscription = ref.read(runtimeProvider).calls.changes.listen((_) {
      _syncScreenAwake();
    });
    final runtime = ref.read(runtimeProvider);
    _avatarSync = AvatarStatusSync(
      // The account the login acts for; the cache only holds that account's
      // rows (ID-03), so this both scopes the loop and stops it when signed out.
      owner: () => runtime.account.accountId,
      refresh: runtime.hostedCharacters.refresh,
    );
    _avatarSubscription = ref.listenManual(charactersProvider, (_, next) {
      final characters = next.asData?.value;
      if (characters != null) _avatarSync.update(characters);
    }, fireImmediately: true);
    _router = ref.read(routerProvider);
    _router.routerDelegate.addListener(_syncAvatars);
    _syncAvatars();
    _syncScreenAwake();
  }

  void _syncAvatars() {
    _avatarSync.setActive(
      _foreground &&
          _router.routerDelegate.currentConfiguration.isNotEmpty &&
          _router.state.uri.path == '/',
    );
  }

  void _syncScreenAwake({bool force = false}) {
    final call = ref.read(runtimeProvider).calls.snapshot;
    _setScreenAwake(
      _foreground && call.active && call.phase != CallPhase.ending,
      force: force,
    );
  }

  void _setScreenAwake(bool enabled, {bool force = false}) {
    if (_screenAwake == enabled && !force) return;
    _screenAwake = enabled;
    // Serialize native operations so a late enable cannot outlive hangup/dispose.
    _screenOperation = _screenOperation
        .then((_) => _toggleScreenAwake(enabled))
        .catchError((Object error, StackTrace stack) {
          if (_screenAwake == enabled) _screenAwake = null;
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'call screen awake',
            ),
          );
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      _syncScreenAwake(force: true);
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      _syncScreenAwake();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(runtimeProvider).calls.end('app_background'));
    }
    _syncAvatars();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.routerDelegate.removeListener(_syncAvatars);
    _avatarSubscription.close();
    _avatarSync.dispose();
    unawaited(_callSubscription.cancel());
    _setScreenAwake(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      // Only following the device leaves the choice to the line below.
      locale: switch (ref.watch(localeControllerProvider)) {
        LanguagePreference.system => null,
        LanguagePreference.zh => const Locale('zh'),
        LanguagePreference.en => const Locale('en'),
      },
      localeListResolutionCallback: (locales, _) => followDevice(locales),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: XiaoyuDesign.theme,
      builder: (context, child) => TooltipVisibility(
        visible: false,
        // Whatever the version gate demands of this build stands over the
        // pages; beneath it the adult confirmation holds the pages until the
        // account has confirmed (SAFE-04); when neither demands anything these
        // are only the tooltip wraps.
        child: UpdateGateOverlay(child: AdultGateOverlay(child: child)),
      ),
    );
  }
}
