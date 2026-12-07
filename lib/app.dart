import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/terminal/terminal.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_tokens.dart';
import 'domain/entities/transaction_entity.dart';
import 'domain/providers/app_providers.dart';
import 'features/categories/budgets_insights_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/debug/sms_debug_screen.dart';
import 'features/debug/terminal_gallery_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/app_lock_service.dart';
import 'features/settings/appearance_screen.dart';
import 'features/settings/lock_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/transactions/transaction_detail_screen.dart';
import 'features/transactions/transactions_screen.dart';

/// Root widget hosting routing, dynamic [TerminalTheme], adaptive Android
/// navigation, App Lock gate, and Recents privacy shield.
class PaisaShApp extends ConsumerStatefulWidget {
  /// Creates the root [PaisaShApp].
  const PaisaShApp({
    this.initialRouteOverride,
    super.key,
  });

  /// Optional initial route override for integration tests.
  final String? initialRouteOverride;

  @override
  ConsumerState<PaisaShApp> createState() => _PaisaShAppState();
}

class _PaisaShAppState extends ConsumerState<PaisaShApp>
    with WidgetsBindingObserver {
  final AppLockService _lockService = AppLockService();
  late final GoRouter _router;
  bool _unlocked = false;
  bool _inBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final settings = ref.read(appearanceControllerProvider);
    _unlocked = !settings.appLockEnabled;

    _router = GoRouter(
      initialLocation: widget.initialRouteOverride ??
          (settings.onboardingCompleted ? '/home' : '/onboarding'),
      routes: <RouteBase>[
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => OnboardingScreen(
            onFinished: () => context.go('/home'),
          ),
        ),
        StatefulShellRoute(
          builder: (context, state, navigationShell) {
            return _PaisaShShell(navigationShell: navigationShell);
          },
          navigatorContainerBuilder: (context, navigationShell, children) {
            return _BranchPagerContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            );
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              preload: true,
              routes: <RouteBase>[
                GoRoute(
                  path: '/home',
                  builder: (context, state) => DashboardScreen(
                    onOpenTransactionDetail: (tx) =>
                        context.push('/tx-detail', extra: tx),
                    onOpenAllTransactions: () => context.go('/activity'),
                    onOpenSmsDebug: () => context.push('/sms-debug'),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              preload: true,
              routes: <RouteBase>[
                GoRoute(
                  path: '/activity',
                  builder: (context, state) => TransactionsScreen(
                    onOpenDetail: (tx) => context.push('/tx-detail', extra: tx),
                    onOpenSmsDebug: () => context.push('/sms-debug'),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              preload: true,
              routes: <RouteBase>[
                GoRoute(
                  path: '/budgets',
                  builder: (context, state) => const BudgetsInsightsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              preload: true,
              routes: <RouteBase>[
                GoRoute(
                  path: '/settings',
                  builder: (context, state) => SettingsScreen(
                    onOpenAppearance: () => context.push('/appearance'),
                    onOpenSmsDebug: () => context.push('/sms-debug'),
                    onOpenGallery: () => context.push('/ui-gallery'),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/tx-detail',
          builder: (context, state) {
            final tx = state.extra! as TransactionEntity;
            return TransactionDetailScreen(transaction: tx);
          },
        ),
        GoRoute(
          path: '/appearance',
          builder: (context, state) => const AppearanceScreen(),
        ),
        GoRoute(
          path: '/sms-debug',
          builder: (context, state) => const SmsDebugScreen(),
        ),
        GoRoute(
          path: '/ui-gallery',
          builder: (context, state) => const TerminalGalleryScreen(),
        ),
        GoRoute(
          path: '/glass-gallery',
          redirect: (_, _) => '/ui-gallery',
        ),
      ],
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(appearanceControllerProvider);
      ref
          .read(smsDataSourceProvider)
          .setPrivacyScreenEnabled(s.privacyRecentsBlur);
      if (s.onboardingCompleted) {
        ref.read(liveSmsServiceProvider).start();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = ref.read(appearanceControllerProvider);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (s.privacyRecentsBlur) {
        setState(() => _inBackground = true);
      }
      if (s.appLockEnabled) {
        setState(() => _unlocked = false);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_inBackground) {
        setState(() => _inBackground = false);
      }
      if (s.onboardingCompleted) {
        ref.read(liveSmsServiceProvider).drainPendingAndSyncRecent();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appearanceControllerProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final platformBrightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final desiredBrightness = switch (s.themeMode) {
          AppThemeMode.light => Brightness.light,
          AppThemeMode.dark || AppThemeMode.amoled => Brightness.dark,
          AppThemeMode.system => platformBrightness,
        };
        final isAmoled = s.themeMode == AppThemeMode.amoled;
        final spec = TerminalPalettes.resolve(
          s.terminalPaletteId,
          brightness: desiredBrightness,
        );
        final resolvedSpec = s.themeMode == AppThemeMode.light &&
                spec.brightness == Brightness.dark
            ? TerminalPalettes.paperLedger
            : (s.themeMode == AppThemeMode.dark || isAmoled) &&
                    spec.brightness == Brightness.light
                ? TerminalPalettes.claudeObsidian
                : spec;

        final dynamicAccent = resolvedSpec.brightness == Brightness.dark
            ? darkDynamic?.primary
            : lightDynamic?.primary;
        final accent = (s.useDynamicColor && dynamicAccent != null)
            ? dynamicAccent
            : Color(s.accentColorValue);

        final terminalThemeData = TerminalThemeData.fromSpec(
          resolvedSpec,
          accentOverride: accent,
          uiFontFamily: s.fontFamily,
          cornerRadius: s.cardRadius,
          borderStyle: s.borderStyle,
          asciiChartsEnabled: s.asciiChartsEnabled,
          showPromptChrome: s.showPromptChrome,
          reduceMotion: s.reduceMotion,
          highContrast: s.highContrast,
          amoled: isAmoled,
        );

        final theme = AppTheme.build(
          brightness: terminalThemeData.brightness,
          accentColor: terminalThemeData.accentColor,
          fontFamily: s.fontFamily,
          backgroundColor: terminalThemeData.backgroundColor,
          surfaceColor: terminalThemeData.surfaceColor,
          borderColor: terminalThemeData.borderColor,
          amoled: isAmoled,
        );

        return MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: theme,
          routerConfig: _router,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(s.textScale),
              ),
              child: TerminalTheme(
                data: terminalThemeData,
                child: ColoredBox(
                  color: terminalThemeData.backgroundColor,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ?child,
                      if (s.appLockEnabled && !_unlocked)
                        AppLockScreen(
                          lockService: _lockService,
                          biometricEnabled: s.biometricLockEnabled,
                          onUnlocked: () => setState(() => _unlocked = true),
                        ),
                      if (_inBackground && s.privacyRecentsBlur)
                        _RecentsPrivacyShield(theme: terminalThemeData),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _RecentsPrivacyShield extends StatelessWidget {
  const _RecentsPrivacyShield({required this.theme});

  final TerminalThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.backgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                TerminalAscii.appAsciiBanner,
                textAlign: TextAlign.center,
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.accentColor,
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              Text(
                'PRIVACY SHIELD ACTIVE',
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.mutedForegroundColor,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaisaShShell extends StatelessWidget {
  const _PaisaShShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<TerminalNavItem> _items = <TerminalNavItem>[
    TerminalNavItem(
      icon: Icons.terminal_outlined,
      selectedIcon: Icons.terminal_rounded,
      label: 'Home',
      commandLabel: '/home',
    ),
    TerminalNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: 'Activity',
      commandLabel: '/activity',
    ),
    TerminalNavItem(
      icon: Icons.pie_chart_outline_rounded,
      selectedIcon: Icons.pie_chart_rounded,
      label: 'Budgets',
      commandLabel: '/budgets',
    ),
    TerminalNavItem(
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
      label: 'Settings',
      commandLabel: '/settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 600;

    void onSelect(int index) {
      navigationShell.goBranch(
        index,
        initialLocation: index == currentIndex,
      );
    }

    if (useRail) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            TerminalNavRail(
              currentIndex: currentIndex,
              items: _items,
              onTap: onSelect,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: TerminalNavBar(
        currentIndex: currentIndex,
        items: _items,
        onTap: onSelect,
      ),
    );
  }
}

/// Custom branch pager container preserving branch navigator state with crisp
/// compositor transitions respecting [TerminalThemeData.reduceMotion].
class _BranchPagerContainer extends StatefulWidget {
  const _BranchPagerContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<_BranchPagerContainer> createState() => _BranchPagerContainerState();
}

class _BranchPagerContainerState extends State<_BranchPagerContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
    value: 1.0,
  );

  int _prevIndex = 0;

  @override
  void didUpdateWidget(_BranchPagerContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _prevIndex = oldWidget.currentIndex;
      if (TerminalTheme.of(context).reduceMotion) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final t = curved.value;
        final animating = t < 1.0 && _prevIndex != widget.currentIndex;

        return Stack(
          fit: StackFit.expand,
          children: List<Widget>.generate(widget.children.length, (i) {
            final isCurrent = i == widget.currentIndex;
            final isOutgoing = animating && i == _prevIndex;
            final visible = isCurrent || isOutgoing;

            Widget child = TickerMode(
              enabled: isCurrent,
              child: IgnorePointer(
                ignoring: !isCurrent,
                child: widget.children[i],
              ),
            );

            if (animating && visible) {
              child = Opacity(
                opacity: isCurrent ? t : (1.0 - t),
                child: child,
              );
            }

            return Offstage(
              offstage: !visible,
              child: child,
            );
          }),
        );
      },
    );
  }
}
