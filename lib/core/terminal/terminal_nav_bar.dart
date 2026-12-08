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
/// hairline pill border, transparent `48×48` inactive icon targets, and a
/// muted tonal active capsule.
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
        if (theme.highContrast && states.contains(WidgetState.selected)) {
          return BorderSide(
            color: theme.accentColor.withValues(alpha: 0.65),
            width: 1,
          );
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space16,
          AppTokens.space4,
          AppTokens.space16,
          AppTokens.space12,
        ),
        child: Center(
          heightFactor: 1.0,
          child: M3EHorizontalFloatingToolbar(
            expanded: true,
            decoration: M3EFloatingToolbarDecoration(
              colors: M3EFloatingToolbarColors(
                toolbarContainerColor: palette.toolbarBg,
                toolbarContentColor: theme.foregroundColor,
                fabContainerColor: palette.activePillBg,
                fabContentColor: palette.activeFg,
              ),
              shape: toolbarShape,
              contentPadding: const EdgeInsets.all(AppTokens.space8),
              containerSize: 64,
              expandedShadowElevation: 0,
              collapsedShadowElevation: 0,
              motion: motion,
            ),
            content: M3EToggleButtonGroup(
              type: M3EButtonGroupType.standard,
              shape: M3EButtonShape.round,
              style: M3EButtonStyle.filled,
              density: M3EButtonGroupDensity.compact,
              spacing: AppTokens.space4,
              neighborSquish: !theme.reduceMotion,
              expandedRatio: theme.reduceMotion ? 0.0 : 0.14,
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
                hPadding: 26,
                iconSize: 22,
                iconGap: 6,
              ),
              decoration: itemDecoration,
              actions: List<M3EToggleButtonGroupAction>.generate(items.length, (
                i,
              ) {
                final item = items[i];
                final selected = i == currentIndex;
                final displayText = item.commandLabel ?? item.label;

                return M3EToggleButtonGroupAction(
                  icon: Icon(selected ? item.selectedIcon : item.icon),
                  checkedLabel: Text(
                    displayText,
                    style: TextStyle(
                      fontFamily: theme.uiFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                      color: palette.activeFg,
                    ),
                  ),
                  semanticLabel: item.label,
                  tooltip: item.label,
                );
              }),
            ),
          ),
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
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: palette.activeFg),
        unselectedIconTheme: IconThemeData(color: palette.inactiveFg),
        selectedLabelTextStyle: TextStyle(
          fontFamily: theme.uiFontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: palette.activeFg,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: theme.uiFontFamily,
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
    required this.activeFg,
    required this.inactiveFg,
  });

  factory _NavChromeColors.fromTheme(TerminalThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final toolbarBg = isDark
        ? (theme.isAmoled
              ? const Color(0xFF07080A)
              : Color.lerp(Colors.black, theme.backgroundColor, 0.45)!)
        : theme.surfaceColor;
    final toolbarBorder = theme.highContrast
        ? theme.foregroundColor.withValues(alpha: 0.48)
        : Color.lerp(
            theme.borderColor,
            theme.foregroundColor,
            isDark ? 0.14 : 0.12,
          )!;
    final activePillBg = Color.alphaBlend(
      theme.accentColor.withValues(
        alpha: isDark
            ? (theme.highContrast ? 0.30 : 0.24)
            : (theme.highContrast ? 0.22 : 0.16),
      ),
      theme.surfaceAltColor,
    );
    final inactiveFg = isDark
        ? Color.lerp(
            theme.mutedForegroundColor,
            theme.foregroundColor,
            theme.highContrast ? 0.65 : 0.35,
          )!
        : theme.mutedForegroundColor;

    return _NavChromeColors(
      toolbarBg: toolbarBg,
      toolbarBorder: toolbarBorder,
      activePillBg: activePillBg,
      activeFg: theme.foregroundColor,
      inactiveFg: inactiveFg,
    );
  }

  final Color toolbarBg;
  final Color toolbarBorder;
  final Color activePillBg;
  final Color activeFg;
  final Color inactiveFg;
}
