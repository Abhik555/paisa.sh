import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../utils/haptics.dart';
import 'terminal_theme.dart';

/// Visual button variants for [TerminalButton].
enum TerminalButtonVariant {
  /// High-emphasis filled button in [TerminalThemeData.accentColor].
  primary,

  /// Outlined 1px hairline button on [TerminalThemeData.surfaceAltColor].
  secondary,

  /// Minimal text-only action button.
  ghost,

  /// Destructive red-tinted action button.
  destructive,
}

/// Tactile Material-compliant terminal button with `>= 48dp` touch target.
class TerminalButton extends StatelessWidget {
  /// Creates a [TerminalButton].
  const TerminalButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = TerminalButtonVariant.primary,
    this.isExpanded = false,
    this.isLoading = false,
    super.key,
  });

  /// Button text label.
  final String label;

  /// Tap callback (`null` renders disabled state).
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Visual button variant.
  final TerminalButtonVariant variant;

  /// Expands to fill available horizontal width when `true`.
  final bool isExpanded;

  /// Shows loading indicator and disables taps when `true`.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final enabled = onPressed != null && !isLoading;

    final Color bg;
    final Color fg;
    final Color border;

    switch (variant) {
      case TerminalButtonVariant.primary:
        bg = theme.accentColor;
        fg = theme.onAccentColor;
        border = theme.accentColor;
      case TerminalButtonVariant.secondary:
        bg = theme.surfaceAltColor;
        fg = theme.foregroundColor;
        border = theme.borderColor;
      case TerminalButtonVariant.ghost:
        bg = Colors.transparent;
        fg = theme.accentColor;
        border = Colors.transparent;
      case TerminalButtonVariant.destructive:
        bg = theme.negativeColor.withValues(alpha: 0.14);
        fg = theme.negativeColor;
        border = theme.negativeColor.withValues(alpha: 0.55);
    }

    final effectiveBg = enabled ? bg : bg.withValues(alpha: 0.45);
    final effectiveFg =
        enabled ? fg : theme.mutedForegroundColor.withValues(alpha: 0.7);
    final effectiveBorder =
        enabled ? border : theme.borderColor.withValues(alpha: 0.6);

    final inner = Row(
      mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading) ...<Widget>[
          SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: effectiveFg,
            ),
          ),
          const SizedBox(width: AppTokens.space8),
        ] else if (icon != null) ...<Widget>[
          Icon(icon, size: 17, color: effectiveFg),
          const SizedBox(width: AppTokens.space8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.monoStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: effectiveFg,
            ),
          ),
        ),
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppTokens.minTouchTarget,
      ),
      child: Material(
        color: effectiveBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.controlRadius),
          side: BorderSide(color: effectiveBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  AppHaptics.light();
                  onPressed?.call();
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space12,
            ),
            child: inner,
          ),
        ),
      ),
    );
  }
}
