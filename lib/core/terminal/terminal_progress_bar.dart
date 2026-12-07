import 'package:material_ui/material_ui.dart';

import 'terminal_ascii.dart';
import 'terminal_theme.dart';

/// Deterministic ASCII block progress bar & precision threshold meter
/// supporting 80% warning and 100% exceeded color states.
class TerminalProgressBar extends StatelessWidget {
  /// Creates a [TerminalProgressBar].
  const TerminalProgressBar({
    required this.progress,
    this.warningAt80 = true,
    this.showPercentLabel = true,
    this.asciiWidth = 18,
    super.key,
  });

  /// Normalized progress (`0.0..1.0+`).
  final double progress;

  /// Turns amber at >=80% and red at >=100% when `true`.
  final bool warningAt80;

  /// Appends percentage label beside the ASCII meter when `true`.
  final bool showPercentLabel;

  /// Number of block cells in the ASCII meter.
  final int asciiWidth;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final clamped = progress.clamp(0.0, 1.0);
    final pct = (progress * 100).round();

    final Color barColor;
    if (warningAt80 && progress >= 1.0) {
      barColor = theme.negativeColor;
    } else if (warningAt80 && progress >= 0.8) {
      barColor = theme.warningColor;
    } else {
      barColor = theme.accentColor;
    }

    if (theme.asciiChartsEnabled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: theme.surfaceAltColor,
          borderRadius: BorderRadius.circular(theme.controlRadius),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  TerminalAscii.blockMeter(progress, width: asciiWidth),
                  style: theme.monoStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: barColor,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
            if (showPercentLabel) ...<Widget>[
              const SizedBox(width: 8),
              Text(
                '$pct%',
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(theme.controlRadius),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 7,
              backgroundColor: theme.surfaceAltColor,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ),
        if (showPercentLabel) ...<Widget>[
          const SizedBox(width: 10),
          Text(
            '$pct%',
            style: theme.monoStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: barColor,
            ),
          ),
        ],
      ],
    );
  }
}
