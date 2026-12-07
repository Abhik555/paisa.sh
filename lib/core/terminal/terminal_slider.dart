import 'package:material_ui/material_ui.dart';

import 'terminal_theme.dart';

/// Terminal parameter slider with tabular monospace value readout.
class TerminalSlider extends StatelessWidget {
  /// Creates a [TerminalSlider].
  const TerminalSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.valueLabel,
    super.key,
  });

  /// Parameter name.
  final String label;

  /// Current numeric value.
  final double value;

  /// Minimum value.
  final double min;

  /// Maximum value.
  final double max;

  /// Optional discrete step count.
  final int? divisions;

  /// Optional formatted readout string.
  final String? valueLabel;

  /// Change callback.
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final readout = valueLabel ?? value.toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.surfaceAltColor,
                borderRadius: BorderRadius.circular(theme.controlRadius),
                border: Border.all(color: theme.borderColor),
              ),
              child: Text(
                readout,
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.accentColor,
                ),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.accentColor,
            inactiveTrackColor: theme.borderColor,
            thumbColor: theme.accentColor,
            overlayColor: theme.accentColor.withValues(alpha: 0.16),
            trackHeight: 3,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
