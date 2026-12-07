import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_theme.dart';

/// Ledger row with `>= 48dp` minimum height, optional tree branch glyph,
/// tabular trailing numeric styling, and Material ink ripple.
class TerminalListTile extends StatelessWidget {
  /// Creates a [TerminalListTile].
  const TerminalListTile({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.dense = false,
    this.padding,
    super.key,
  });

  /// Primary title widget.
  final Widget title;

  /// Optional subtitle widget (automatically styled in muted terminal text).
  final Widget? subtitle;

  /// Optional leading icon or category badge.
  final Widget? leading;

  /// Optional trailing amount or switch widget.
  final Widget? trailing;

  /// Tap callback.
  final VoidCallback? onTap;

  /// Long-press callback.
  final VoidCallback? onLongPress;

  /// Compact vertical density flag.
  final bool dense;

  /// Custom padding override.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final verticalPad = dense ? AppTokens.space8 : AppTokens.space12;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(theme.controlRadius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTokens.minTouchTarget),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: verticalPad,
              ),
          child: Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: AppTokens.space12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DefaultTextStyle.merge(
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: theme.foregroundColor,
                        fontSize: dense ? 14 : 15,
                      ),
                      child: title,
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: theme.monoStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: theme.mutedForegroundColor,
                        ),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppTokens.space12),
                DefaultTextStyle.merge(
                  style: theme.monoStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: theme.foregroundColor,
                  ),
                  child: trailing!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
