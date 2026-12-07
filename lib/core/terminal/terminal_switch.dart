import 'package:material_ui/material_ui.dart';

import '../utils/haptics.dart';
import 'terminal_theme.dart';

/// Material-compliant switch themed for Terminal UI (`48dp` minimum tap zone).
class TerminalSwitch extends StatelessWidget {
  /// Creates a [TerminalSwitch].
  const TerminalSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  /// Current toggle state.
  final bool value;

  /// Callback invoked on toggle.
  final ValueChanged<bool>? onChanged;

  /// Optional screen-reader label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);

    final widgetSwitch = Switch(
      value: value,
      onChanged: onChanged == null
          ? null
          : (next) {
              AppHaptics.selection();
              onChanged!(next);
            },
      activeThumbColor: theme.onAccentColor,
      activeTrackColor: theme.accentColor,
      inactiveThumbColor: theme.mutedForegroundColor,
      inactiveTrackColor: theme.surfaceAltColor,
      trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) {
          return theme.accentColor;
        }
        return theme.borderColor;
      }),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    if (semanticLabel != null) {
      return Semantics(
        toggled: value,
        label: semanticLabel,
        child: widgetSwitch,
      );
    }
    return widgetSwitch;
  }
}
