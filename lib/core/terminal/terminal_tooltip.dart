import 'package:material_ui/material_ui.dart';

import 'terminal_theme.dart';

/// Monospace tooltip wrapper themed to [TerminalThemeData].
class TerminalTooltip extends StatelessWidget {
  /// Creates a [TerminalTooltip].
  const TerminalTooltip({
    required this.message,
    required this.child,
    super.key,
  });

  /// Tooltip explanation text.
  final String message;

  /// Target widget.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return Tooltip(
      message: message,
      textStyle: theme.monoStyle(
        fontSize: 11.5,
        color: theme.foregroundColor,
      ),
      decoration: BoxDecoration(
        color: theme.surfaceAltColor,
        borderRadius: BorderRadius.circular(theme.controlRadius),
        border: Border.all(color: theme.borderColor),
      ),
      child: child,
    );
  }
}
