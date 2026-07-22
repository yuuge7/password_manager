import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:home_widget/home_widget.dart';

import 'l10n/app_localizations.dart';
import 'models/vault_entry.dart';
import 'providers/locale_provider.dart';
import 'providers/security_settings_provider.dart';
import 'providers/theme_mode_provider.dart';
import 'screens/add_password_screen.dart';
import 'screens/backup_export_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/edit_password_screen.dart';
import 'screens/launch_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/password_details_screen.dart';
import 'screens/restore_vault_screen.dart';
import 'screens/setup_vault_screen.dart';
import 'screens/password_generator_screen.dart';
import 'screens/security_stats_screen.dart';
import 'screens/vault_unlock_screen.dart';
import 'theme/theme.dart';
import 'vault/vault_notifier.dart';
import 'vault/vault_paths.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

CustomTransitionPage<void> _fadePage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      );
    },
  );
}

CustomTransitionPage<void> _slideUpPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const LaunchScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: '/setup',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const SetupVaultScreen(),
        ),
      ),
      GoRoute(
        path: '/restore',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const RestoreVaultScreen(),
        ),
      ),
      GoRoute(
        path: '/unlock',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const VaultUnlockScreen(),
        ),
      ),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const VaultDashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/add',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _slideUpPage(
          key: state.pageKey,
          child: const AddPasswordScreen(),
        ),
      ),
      GoRoute(
        path: '/generator',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _slideUpPage(
          key: state.pageKey,
          child: const PasswordGeneratorScreen(embedded: false),
        ),
      ),
      GoRoute(
        path: '/edit',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final entry = state.extra as VaultEntry?;
          return _slideUpPage(
            key: state.pageKey,
            child: EditPasswordScreen(entry: entry),
          );
        },
      ),
      GoRoute(
        path: '/details',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final entry = state.extra as VaultEntry?;
          return _slideUpPage(
            key: state.pageKey,
            child: PasswordDetailsScreen(entry: entry),
          );
        },
      ),
      GoRoute(
        path: '/backup',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const BackupExportScreen(),
        ),
      ),
      GoRoute(
        path: '/stats',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const SecurityStatsScreen(),
        ),
      ),
    ],
  );
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VaultPaths.init();
  runApp(
    const ProviderScope(
      child: EtherealVaultApp(),
    ),
  );
}

class EtherealVaultApp extends ConsumerStatefulWidget {
  const EtherealVaultApp({super.key});

  @override
  ConsumerState<EtherealVaultApp> createState() => _EtherealVaultAppState();
}

class _EtherealVaultAppState extends ConsumerState<EtherealVaultApp>
    with WidgetsBindingObserver {
  /// When the app was last backgrounded while unlocked, used to decide whether
  /// enough time has passed to auto-lock on the next resume.
  DateTime? _backgroundedAt;

  /// Home-screen widget button taps arrive here (both the cold-start launch URI
  /// and, while running, the live stream).
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _widgetClickSub = HomeWidget.widgetClicked.listen(_onWidgetLaunch);
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_onWidgetLaunch);
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Routes a home-screen widget tap. Only `etherealvault://generate` needs
  /// special handling — it layers the generator on top once the initial launch
  /// routing has settled. `etherealvault://open` (and anything else) just uses
  /// the normal launch flow, which already lands on the unlock screen.
  Future<void> _onWidgetLaunch(Uri? uri) async {
    if (uri == null || uri.host != 'generate') return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    ref.read(goRouterProvider).push('/generator');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    final vault = ref.read(vaultNotifierProvider);
    switch (lifecycleState) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (vault.phase == VaultPhase.unlocked) {
          _backgroundedAt = DateTime.now();
        }
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since == null) return;
        // Bridge OS excursions (e.g. the file picker) that background the app.
        if (ref.read(securitySettingsProvider.notifier).consumeSuppressResume()) {
          return;
        }
        final autoLock = ref.read(securitySettingsProvider).autoLock;
        final elapsed = DateTime.now().difference(since);
        if (ref.read(vaultNotifierProvider).phase == VaultPhase.unlocked &&
            elapsed >= autoLock) {
          ref.read(vaultNotifierProvider.notifier).lock();
          ref.read(goRouterProvider).go('/unlock');
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Ethereal Vault',
      debugShowCheckedModeBanner: false,
      theme: vaultTheme(Brightness.light),
      darkTheme: vaultTheme(Brightness.dark),
      themeMode: themeMode,
      locale: locale,
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
