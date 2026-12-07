import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/haptics.dart';
import 'terminal_theme.dart';

/// Crisp terminal segmented tab strip inside a 1px hairline container.
class TerminalSegmentedControl<T> extends StatelessWidget {
  /// Creates a [TerminalSegmentedControl].
  const TerminalSegmentedControl({
    required this.segments,
    required this.selectedValue,
    required this.onChanged,
    super.key,
  });

  /// Ordered map of `value -> label`.
  final Map<T, String> segments;

  /// Active value.
  final T selectedValue;

  /// Selection callback.
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.surfaceAltColor,
        borderRadius: BorderRadius.circular(theme.controlRadius),
        border: Border.all(color: theme.borderColor),
      ),
      child: Row(
        children: segments.entries.map((entry) {
          final selected = entry.key == selectedValue;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: entry.value,
              child: InkWell(
                onTap: () {
                  if (!selected) {
                    AppHaptics.selection();
                    onChanged(entry.key);
                  }
                },
                borderRadius: BorderRadius.circular(
                  (theme.controlRadius - 2).clamp(0, 8),
                ),
                child: AnimatedContainer(
                  duration: theme.reduceMotion
                      ? Duration.zero
                      : AppTokens.fastDuration,
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(
                    minHeight: AppTokens.minTouchTarget,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? theme.surfaceColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      (theme.controlRadius - 2).clamp(0, 8),
                    ),
                    border: selected
                        ? Border.all(color: theme.accentColor.withValues(alpha: 0.7))
                        : null,
                  ),
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.monoStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? theme.accentColor
                          : theme.mutedForegroundColor,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
