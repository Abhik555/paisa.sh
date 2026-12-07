import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'terminal_theme.dart';

/// Monospace-styled terminal input field with crisp 1px focus border.
class TerminalTextField extends StatelessWidget {
  /// Creates a [TerminalTextField].
  const TerminalTextField({
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    super.key,
  });

  /// Text controller.
  final TextEditingController? controller;

  /// Placeholder hint text.
  final String? hintText;

  /// Field label.
  final String? labelText;

  /// Optional leading icon.
  final IconData? prefixIcon;

  /// Optional command prefix string (e.g. `>` or `₹`).
  final String? prefixText;

  /// Optional trailing widget.
  final Widget? suffix;

  /// Change callback.
  final ValueChanged<String>? onChanged;

  /// Submit callback.
  final ValueChanged<String>? onSubmitted;

  /// Keyboard input type.
  final TextInputType? keyboardType;

  /// Maximum lines.
  final int maxLines;

  /// Obscures text when `true`.
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(theme.controlRadius),
      borderSide: BorderSide(color: theme.borderColor, width: 1),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(theme.controlRadius),
      borderSide: BorderSide(color: theme.accentColor, width: 1.5),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      maxLines: maxLines,
      obscureText: obscureText,
      style: theme.monoStyle(
        fontSize: 13.5,
        color: theme.foregroundColor,
      ),
      cursorColor: theme.accentColor,
      decoration: InputDecoration(
        filled: true,
        fillColor: theme.surfaceAltColor,
        hintText: hintText,
        labelText: labelText,
        hintStyle: theme.monoStyle(
          fontSize: 13,
          color: theme.mutedForegroundColor,
        ),
        labelStyle: theme.monoStyle(
          fontSize: 12.5,
          color: theme.mutedForegroundColor,
        ),
        prefixText: prefixText,
        prefixStyle: theme.monoStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: theme.accentColor,
        ),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 18, color: theme.accentColor)
            : null,
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space12,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: focusedBorder,
      ),
    );
  }
}
