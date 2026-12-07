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

/// Compact-width bottom navigation bar styled cleanly for terminal surfaces
/// while honoring Android Material 3 touch targets (`>= 48dp`) and safe-area
/// insets.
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

    return Material(
      color: theme.surfaceColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.borderColor, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List<Widget>.generate(items.length, (i) {
                final item = items[i];
                final selected = i == currentIndex;
                final fg = selected
                    ? theme.accentColor
                    : theme.mutedForegroundColor;
                final displayText = item.commandLabel ?? item.label;
                final animDuration = theme.reduceMotion
                    ? Duration.zero
                    : AppTokens.fastDuration;

                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: item.label,
                    child: InkWell(
                      onTap: () {
                        if (i != currentIndex) {
                          AppHaptics.selection();
                        }
                        onTap(i);
                      },
                      child: SizedBox(
                        height: 64,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            AnimatedContainer(
                              duration: animDuration,
                              curve: Curves.easeOutCubic,
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    selected ? AppTokens.space16 : AppTokens.space12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.accentColor.withValues(alpha: 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  theme.controlRadius,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? theme.accentColor.withValues(alpha: 0.45)
                                      : Colors.transparent,
                                ),
                              ),
                              child: AnimatedScale(
                                duration: animDuration,
                                curve: Curves.easeOutCubic,
                                scale: selected && !theme.reduceMotion ? 1.06 : 1.0,
                                child: Icon(
                                  selected ? item.selectedIcon : item.icon,
                                  size: 20,
                                  color: fg,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedDefaultTextStyle(
                              duration: animDuration,
                              curve: Curves.easeOutCubic,
                              style: theme.monoStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: fg,
                              ),
                              child: Text(
                                displayText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Expanded-width (tablet/foldable) side [NavigationRail] matching
/// [TerminalNavBar] semantics per Android adaptive guidelines.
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
        indicatorColor: theme.accentColor.withValues(alpha: 0.16),
        selectedIconTheme: IconThemeData(color: theme.accentColor),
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
