import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/haptics.dart';
import 'terminal_theme.dart';

/// Destination descriptor for [TerminalNavBar] and [TerminalNavRail].
class TerminalNavItem {
  /// Creates a [TerminalNavItem].
  const TerminalNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.commandLabel,
  });

  /// Default icon.
  final IconData icon;

  /// Active selected icon.
  final IconData selectedIcon;

  /// Accessible & Material label (e.g. `Home`).
  final String label;

  /// Optional compact override label (defaults to [label]).
  final String? commandLabel;
}

/// Compact-width floating Material 3 Expressive navigation bar styled with
/// active [TerminalTheme] CLI colors, zero ambient shadow, a crisp `1dp`
/// hairline pill border, full-margin width aligned with screen cards,
/// transparent `48×48` inactive icon targets, and a hairline-accented active
/// capsule matching Paisa.sh's terminal chip language.
class TerminalNavBar extends StatelessWidget {
  /// Creates a [TerminalNavBar].
  const TerminalNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    super.key,
  });

  /// Currently selected branch index.
  final int currentIndex;

  /// Navigation items (3–5 destinations).
  final List<TerminalNavItem> items;

  /// Selection callback.
  final ValueChanged<int> onTap;

  double _measureActiveLabelWidth(
    BuildContext context,
    TerminalThemeData theme,
  ) {
    if (currentIndex < 0 || currentIndex >= items.length) return 0;
    final item = items[currentIndex];
    final displayText = item.commandLabel ?? item.label;
    final painter = TextPainter(
      text: TextSpan(
        text: displayText,
        style: theme.monoStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: theme.foregroundColor,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final palette = _NavChromeColors.fromTheme(theme);
    final motion = theme.reduceMotion
        ? M3EMotion.standardEffectsFast
        : M3EMotion.expressiveSpatialFast;

    final toolbarShape = StadiumBorder(
      side: BorderSide(color: palette.toolbarBorder, width: 1),
    );

    final itemDecoration = M3EToggleButtonDecoration(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return palette.activePillBg;
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return palette.activeFg;
        }
        return palette.inactiveFg;
      }),
      overlayColor: WidgetStatePropertyAll<Color>(
        theme.foregroundColor.withValues(alpha: 0.08),
      ),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return BorderSide(color: palette.activePillBorder, width: 1);
        }
        return BorderSide.none;
      }),
      motion: motion,
      haptic: M3EHapticFeedback.none,
      borderRadius: 24,
      uncheckedRadius: 24,
      checkedRadius: 24,
      hoveredRadius: 24,
      pressedRadius: 20,
    );

    const double hPadding = 26;
    const double iconSize = 22;
    const double iconGap = 6;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space16,
          AppTokens.space4,
          AppTokens.space16,
          AppTokens.space8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 360.0;
            final innerWidth = (maxWidth - 12).clamp(200.0, double.infinity);

            final activeLabelWidth = _measureActiveLabelWidth(context, theme);
            final checkedWidth =
                (hPadding * 2) + iconSize + iconGap + activeLabelWidth;
            final uncheckedTotal =
                (items.length - 1).clamp(0, items.length) *
                AppTokens.minTouchTarget;
            final remaining = innerWidth - checkedWidth - uncheckedTotal;
            final gapCount = (items.length - 1).clamp(1, items.length);
            // Leave a tiny 4dp margin against rounding jitter so scroll
            // overflow never activates on compact 360dp viewports.
            final dynamicSpacing = items.length > 1
                ? ((remaining - 4) / gapCount).clamp(4.0, 48.0)
                : 0.0;

            return M3EHorizontalFloatingToolbar(
              expanded: true,
              decoration: M3EFloatingToolbarDecoration(
                colors: M3EFloatingToolbarColors(
                  toolbarContainerColor: palette.toolbarBg,
                  toolbarContentColor: theme.foregroundColor,
                  fabContainerColor: palette.activePillBg,
                  fabContentColor: palette.activeFg,
                ),
                shape: toolbarShape,
                contentPadding: const EdgeInsets.all(6),
                containerSize: 60,
                expandedShadowElevation: 0,
                collapsedShadowElevation: 0,
                motion: motion,
              ),
              content: SizedBox(
                width: innerWidth,
                child: Center(
                  child: M3EToggleButtonGroup(
                    type: M3EButtonGroupType.standard,
                    shape: M3EButtonShape.round,
                    style: M3EButtonStyle.filled,
                    density: M3EButtonGroupDensity.compact,
                    spacing: dynamicSpacing,
                    neighborSquish: !theme.reduceMotion,
                    expandedRatio: theme.reduceMotion ? 0.0 : 0.12,
                    overflow: M3EButtonGroupOverflow.scroll,
                    selectedIndex: currentIndex,
                    onSelectedIndexChanged: (nextIndex) {
                      if (nextIndex == null) {
                        onTap(currentIndex);
                        return;
                      }
                      if (nextIndex != currentIndex) {
                        AppHaptics.selection();
                      }
                      onTap(nextIndex);
                    },
                    // hPadding = 26 -> unchecked icon-only halves to 13dp/side
                    // (13 + 22 + 13 = 48dp exact circle), checked shows icon + label.
                    size: M3EButtonSize.custom(
                      height: AppTokens.minTouchTarget,
                      hPadding: hPadding,
                      iconSize: iconSize,
                      iconGap: iconGap,
                    ),
                    decoration: itemDecoration,
                    actions: List<M3EToggleButtonGroupAction>.generate(
                      items.length,
                      (i) {
                        final item = items[i];
                        final selected = i == currentIndex;
                        final displayText = item.commandLabel ?? item.label;

                        return M3EToggleButtonGroupAction(
                          icon: Icon(
                            selected ? item.selectedIcon : item.icon,
                            color: selected
                                ? palette.activeIconFg
                                : palette.inactiveFg,
                          ),
                          checkedIcon: Icon(
                            item.selectedIcon,
                            color: palette.activeIconFg,
                          ),
                          checkedLabel: Text(
                            displayText,
                            style: theme.monoStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: palette.activeFg,
                            ),
                          ),
                          semanticLabel: item.label,
                          tooltip: item.label,
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Expanded-width (tablet/foldable) side navigation rail matching
/// [TerminalNavBar] semantics and active CLI theming.
class TerminalNavRail extends StatelessWidget {
  /// Creates a [TerminalNavRail].
  const TerminalNavRail({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    super.key,
  });

  /// Currently selected branch index.
  final int currentIndex;

  /// Navigation destinations.
  final List<TerminalNavItem> items;

  /// Selection callback.
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final palette = _NavChromeColors.fromTheme(theme);

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        border: Border(right: BorderSide(color: theme.borderColor, width: 1)),
      ),
      child: NavigationRail(
        backgroundColor: Colors.transparent,
        selectedIndex: currentIndex,
        onDestinationSelected: (i) {
          if (i != currentIndex) {
            AppHaptics.selection();
          }
          onTap(i);
        },
        labelType: NavigationRailLabelType.all,
        indicatorColor: palette.activePillBg,
        indicatorShape: StadiumBorder(
          side: BorderSide(color: palette.activePillBorder, width: 1),
        ),
        selectedIconTheme: IconThemeData(color: palette.activeIconFg),
        unselectedIconTheme: IconThemeData(color: palette.inactiveFg),
        selectedLabelTextStyle: theme.monoStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: palette.activeFg,
        ),
        unselectedLabelTextStyle: theme.monoStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: palette.inactiveFg,
        ),
        destinations: items
            .map(
              (item) => NavigationRailDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: Text(item.commandLabel ?? item.label),
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _NavChromeColors {
  const _NavChromeColors({
    required this.toolbarBg,
    required this.toolbarBorder,
    required this.activePillBg,
    required this.activePillBorder,
    required this.activeFg,
    required this.activeIconFg,
    required this.inactiveFg,
  });

  factory _NavChromeColors.fromTheme(TerminalThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final toolbarBg = isDark
        ? (theme.isAmoled
              ? const Color(0xFF060709)
              : Color.lerp(Colors.black, theme.backgroundColor, 0.55)!)
        : theme.surfaceColor;
    final toolbarBorder = theme.highContrast
        ? theme.foregroundColor.withValues(alpha: 0.48)
        : theme.borderColor;
    // Matches TerminalChip / TerminalSegmentedControl active state:
    // subtle accent wash over surface with a crisp 1dp accent hairline.
    final activePillBg = Color.alphaBlend(
      theme.accentColor.withValues(
        alpha: isDark
            ? (theme.highContrast ? 0.22 : 0.16)
            : (theme.highContrast ? 0.18 : 0.13),
      ),
      isDark ? theme.surfaceColor : theme.surfaceAltColor,
    );
    final activePillBorder = theme.accentColor.withValues(
      alpha: theme.highContrast ? 0.92 : 0.72,
    );
    final inactiveFg = isDark
        ? Color.lerp(
            theme.mutedForegroundColor,
            theme.foregroundColor,
            theme.highContrast ? 0.60 : 0.24,
          )!
        : theme.mutedForegroundColor;

    return _NavChromeColors(
      toolbarBg: toolbarBg,
      toolbarBorder: toolbarBorder,
      activePillBg: activePillBg,
      activePillBorder: activePillBorder,
      activeFg: theme.foregroundColor,
      activeIconFg: theme.accentColor,
      inactiveFg: inactiveFg,
    );
  }

  final Color toolbarBg;
  final Color toolbarBorder;
  final Color activePillBg;
  final Color activePillBorder;
  final Color activeFg;
  final Color activeIconFg;
  final Color inactiveFg;
}
