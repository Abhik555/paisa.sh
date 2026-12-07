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
/// opaque active [TerminalTheme] CLI colors, exact circular (`48×48`) icon
/// targets, a round active capsule, and zero surrounding background box so it
/// floats cleanly above scrollable content.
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
    final motion = theme.reduceMotion
        ? M3EMotion.standardEffectsFast
        : M3EMotion.expressiveSpatialFast;

    final toolbarBg = Color.alphaBlend(
      theme.foregroundColor.withValues(alpha: 0.05),
      theme.surfaceColor,
    );
    final toolbarShape = StadiumBorder(
      side: BorderSide(color: theme.borderColor, width: 1),
    );

    final itemDecoration = M3EToggleButtonDecoration(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return theme.accentColor;
        }
        return theme.surfaceAltColor;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return theme.onAccentColor;
        }
        return theme.mutedForegroundColor;
      }),
      side: const WidgetStatePropertyAll<BorderSide>(BorderSide.none),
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
                toolbarContainerColor: toolbarBg,
                toolbarContentColor: theme.foregroundColor,
                fabContainerColor: theme.accentColor,
                fabContentColor: theme.onAccentColor,
              ),
              shape: toolbarShape,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              containerSize: 64,
              expandedShadowElevation: 6,
              collapsedShadowElevation: 6,
              motion: motion,
            ),
            content: M3EToggleButtonGroup(
              type: M3EButtonGroupType.standard,
              shape: M3EButtonShape.round,
              style: M3EButtonStyle.filled,
              density: M3EButtonGroupDensity.compact,
              spacing: 8,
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
                    style: theme.monoStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.onAccentColor,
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
        indicatorColor: theme.accentColor,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: theme.onAccentColor),
        unselectedIconTheme: IconThemeData(color: theme.mutedForegroundColor),
        selectedLabelTextStyle: theme.monoStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: theme.accentColor,
        ),
        unselectedLabelTextStyle: theme.monoStyle(
          fontSize: 11,
          color: theme.mutedForegroundColor,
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
