import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_button.dart';
import 'terminal_theme.dart';

/// Material-compliant terminal modal dialog with crisp 1px hairline border.
class TerminalDialog extends StatelessWidget {
  /// Creates a [TerminalDialog].
  const TerminalDialog({
    required this.title,
    required this.content,
    this.actions = const <Widget>[],
    super.key,
  });

  /// Dialog heading.
  final String title;

  /// Body content widget.
  final Widget content;

  /// Action row widgets.
  final List<Widget> actions;

  /// Shows a confirmation dialog returning `true` if confirmed.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => TerminalDialog(
        title: title,
        content: Text(message),
        actions: <Widget>[
          TerminalButton(
            label: cancelLabel,
            variant: TerminalButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          const SizedBox(width: AppTokens.space8),
          TerminalButton(
            label: confirmLabel,
            variant: destructive
                ? TerminalButtonVariant.destructive
                : TerminalButtonVariant.primary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);

    return Dialog(
      backgroundColor: theme.surfaceColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(theme.effectiveRadius),
        side: BorderSide(color: theme.borderColor, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: theme.foregroundColor,
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.mutedForegroundColor,
                ),
                child: content,
              ),
              if (actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTokens.space20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
