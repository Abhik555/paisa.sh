import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_theme.dart';

/// Crisp 1px hairline-bordered terminal panel for structured ledger content.
class TerminalCard extends StatelessWidget {
  /// Creates a [TerminalCard].
  const TerminalCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.space16),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.highlighted = false,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  /// Inner content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Optional outer margin.
  final EdgeInsetsGeometry? margin;

  /// Optional surface background override.
  final Color? backgroundColor;

  /// Optional border color override.
  final Color? borderColor;

  /// Optional border radius override.
  final double? borderRadius;

  /// Highlights the full perimeter border in [TerminalThemeData.accentColor].
  final bool highlighted;

  /// Optional tap callback with Material ink feedback.
  final VoidCallback? onTap;

  /// Optional accessibility label when [onTap] is provided.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final radius = borderRadius ?? theme.effectiveRadius;
    final resolvedBorder = borderColor ??
        (highlighted
            ? theme.accentColor.withValues(alpha: 0.72)
            : theme.borderColor);
    final resolvedBg = backgroundColor ?? theme.surfaceColor;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: resolvedBorder, width: 1),
    );

    Widget content = Padding(padding: padding, child: child);

    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      );
      if (semanticLabel != null) {
        content = Semantics(
          button: true,
          label: semanticLabel,
          child: content,
        );
      }
    }

    return Container(
      margin: margin,
      child: Material(
        color: resolvedBg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}

/// Subtle motion wrapper keeping content immediately readable (zero opacity
/// hiding) while honoring [TerminalThemeData.reduceMotion].
class TerminalEntrance extends StatelessWidget {
  /// Creates a [TerminalEntrance].
  const TerminalEntrance({
    required this.child,
    this.delayMs = 0,
    super.key,
  });

  /// Child widget.
  final Widget child;

  /// Optional sequence index retained for API compatibility.
  final int delayMs;

  @override
  Widget build(BuildContext context) => child;
}
