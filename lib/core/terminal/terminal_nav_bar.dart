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

  /// Default outline icon.
  final IconData icon;

  /// Active selected icon.
  final IconData selectedIcon;

  /// Accessible & Material label (e.g. `Home`).
  final String label;

  /// Optional compact override label (defaults to [label]).
  final String? commandLabel;
}

/// Compact-width Material 3 Expressive floating navigation bar styled with
/// active [TerminalTheme] CLI colors, monospace labels, zero shadows, and
/// `48dp` touch targets.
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
    final isSharp = theme.borderStyle == TerminalBorderStyle.sharpGrid;
    final motion = theme.reduceMotion
        ? M3EMotion.standardEffectsFast
        : M3EMotion.expressiveSpatialFast;

    final toolbarRadius = isSharp
        ? 0.0
        : (theme.borderStyle == TerminalBorderStyle.hairline ? 20.0 : 32.0);
    final toolbarShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(toolbarRadius),
      side: BorderSide(color: theme.borderColor, width: 1),
    );

    final buttonRadius = isSharp ? 0.0 : 24.0;
    final checkedRadius = isSharp ? 0.0 : 14.0;
    final pressedRadius = isSharp ? 0.0 : 10.0;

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
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return BorderSide(color: theme.accentColor, width: 1);
        }
        return BorderSide(color: theme.borderColor, width: 1);
      }),
      motion: motion,
      haptic: M3EHapticFeedback.none,
      borderRadius: buttonRadius,
      uncheckedRadius: buttonRadius,
      checkedRadius: checkedRadius,
      pressedRadius: pressedRadius,
      hoveredRadius: isSharp ? 0.0 : 18.0,
    );

    return ColoredBox(
      color: theme.backgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space12,
          ),
          child: Center(
            heightFactor: 1.0,
            child: M3EHorizontalFloatingToolbar(
              expanded: true,
              decoration: M3EFloatingToolbarDecoration(
                colors: M3EFloatingToolbarColors(
                  toolbarContainerColor: theme.surfaceColor,
                  toolbarContentColor: theme.foregroundColor,
                  fabContainerColor: theme.accentColor,
                  fabContentColor: theme.onAccentColor,
                ),
                shape: toolbarShape,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                containerSize: 64,
                expandedShadowElevation: 0,
                collapsedShadowElevation: 0,
                motion: motion,
              ),
              content: M3EToggleButtonGroup(
                type: M3EButtonGroupType.standard,
                shape: isSharp ? M3EButtonShape.square : M3EButtonShape.round,
                style: M3EButtonStyle.filled,
                density: M3EButtonGroupDensity.compact,
                spacing: 6,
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
                size: M3EButtonSize.custom(
                  height: AppTokens.minTouchTarget,
                  hPadding: 14,
                  iconSize: 20,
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
    final isSharp = theme.borderStyle == TerminalBorderStyle.sharpGrid;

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
        indicatorShape: isSharp
            ? const RoundedRectangleBorder()
            : const StadiumBorder(),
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
