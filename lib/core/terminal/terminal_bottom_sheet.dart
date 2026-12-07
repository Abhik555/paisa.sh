import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_theme.dart';

/// Displays a Material bottom sheet styled as an opaque terminal drawer
/// with top hairline border, drag handle, and safe IME/navigation insets.
Future<T?> showTerminalBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) {
  final parentTheme = TerminalTheme.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return TerminalTheme(
        data: parentTheme,
        child: TerminalBottomSheet(
          title: title,
          child: builder(ctx),
        ),
      );
    },
  );
}

/// Terminal-styled modal bottom sheet container.
class TerminalBottomSheet extends StatelessWidget {
  /// Creates a [TerminalBottomSheet].
  const TerminalBottomSheet({
    required this.title,
    required this.child,
    super.key,
  });

  /// Sheet title.
  final String title;

  /// Sheet body.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final radius = theme.effectiveRadius;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      padding: EdgeInsets.only(bottom: viewInsets),
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        border: Border(
          top: BorderSide(color: theme.borderColor, width: 1),
          left: BorderSide(color: theme.borderColor, width: 1),
          right: BorderSide(color: theme.borderColor, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: AppTokens.space12),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                AppTokens.space12,
                AppTokens.space8,
                AppTokens.space12,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: theme.foregroundColor,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: Icon(
                      Icons.close_rounded,
                      color: theme.mutedForegroundColor,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.borderColor),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
