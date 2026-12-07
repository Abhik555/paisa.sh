import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/haptics.dart';
import 'terminal_theme.dart';

/// Selectable slash/detent chip with `48dp` minimum vertical hit-area wrapper.
class TerminalChip extends StatelessWidget {
  /// Creates a [TerminalChip].
  const TerminalChip({
    required this.label,
    this.icon,
    this.selected = false,
    this.showDetentPrefix = false,
    this.onTap,
    this.onDelete,
    this.color,
    super.key,
  });

  /// Chip text.
  final String label;

  /// Optional leading icon.
  final IconData? icon;

  /// Active selection state.
  final bool selected;

  /// Prepends `[*]` / `[ ]` detent markers when `true` and [icon] is null.
  final bool showDetentPrefix;

  /// Tap callback.
  final VoidCallback? onTap;

  /// Optional trailing delete action (renders `×`).
  final VoidCallback? onDelete;

  /// Optional semantic tint color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final accent = color ?? theme.accentColor;

    final bg = selected
        ? accent.withValues(alpha: theme.brightness == Brightness.dark ? 0.18 : 0.14)
        : theme.surfaceAltColor;
    final border = selected ? accent : theme.borderColor;
    final fg = selected ? accent : theme.mutedForegroundColor;
    final textColor = selected ? theme.foregroundColor : theme.mutedForegroundColor;

    final prefix = showDetentPrefix && icon == null
        ? (selected ? '[*] ' : '[ ] ')
        : '';

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppTokens.minTouchTarget,
        ),
        child: AnimatedContainer(
          duration: theme.reduceMotion
              ? Duration.zero
              : AppTokens.fastDuration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(theme.controlRadius),
            border: Border.all(color: border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap != null
                  ? () {
                      AppHaptics.selection();
                      onTap?.call();
                    }
                  : null,
              child: Padding(
                padding: EdgeInsets.only(
                  left: AppTokens.space12,
                  right: onDelete != null ? 4 : AppTokens.space12,
                  top: 10,
                  bottom: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(icon, size: 15, color: fg),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      '$prefix$label',
                      style: theme.monoStyle(
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                    if (onDelete != null) ...<Widget>[
                      const SizedBox(width: 4),
                      InkResponse(
                        onTap: onDelete,
                        radius: 20,
                        child: SizedBox(
                          width: 32,
                          height: 28,
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
