import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_ascii.dart';
import 'terminal_theme.dart';

/// Material-compliant terminal top app bar with command prompt title,
/// optional offline indicator, and 48dp action targets.
class TerminalAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a [TerminalAppBar].
  const TerminalAppBar({
    required this.title,
    this.commandArgs,
    this.showBackButton = false,
    this.showOfflineBadge = false,
    this.actions = const <Widget>[],
    super.key,
  });

  /// Primary command/screen title (e.g. `paisa.sh` or `activity`).
  final String title;

  /// Optional inline flag/args suffix (e.g. `--month` or `--timeline`).
  final String? commandArgs;

  /// Displays a standard Android back button when `true`.
  final bool showBackButton;

  /// Displays the `[● LOCAL]` offline status badge when `true`.
  final bool showOfflineBadge;

  /// Right-hand action buttons (`IconButton`s with 48dp targets).
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final promptPrefix = theme.showPromptChrome ? '> ' : '';

    return Material(
      color: theme.backgroundColor,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.borderColor, width: 1),
            ),
          ),
          child: Row(
            children: <Widget>[
              if (showBackButton)
                IconButton(
                  tooltip: 'Back',
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: theme.foregroundColor,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              else
                const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            if (promptPrefix.isNotEmpty)
                              TextSpan(
                                text: promptPrefix,
                                style: theme.monoStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: theme.accentColor,
                                ),
                              ),
                            TextSpan(
                              text: title,
                              style: theme.monoStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: theme.foregroundColor,
                              ),
                            ),
                            if (commandArgs != null && commandArgs!.isNotEmpty)
                              TextSpan(
                                text: ' $commandArgs',
                                style: theme.monoStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: theme.mutedForegroundColor,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showOfflineBadge) ...<Widget>[
                      const SizedBox(width: AppTokens.space8),
                      const TerminalOfflineBadge(),
                    ],
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
