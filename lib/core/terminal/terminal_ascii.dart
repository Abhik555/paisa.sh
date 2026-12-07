import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'terminal_theme.dart';

/// Pure ASCII / Unicode telemetry formatters and Claude Code TUI widgets.
class TerminalAscii {
  const TerminalAscii._();

  static const List<String> _sparkGlyphs = <String>[
    '▁',
    '▂',
    '▃',
    '▄',
    '▅',
    '▆',
    '▇',
    '█',
  ];

  /// Converts numeric [values] into a compact Unicode block sparkline
  /// (`▁▂▄▃▆▅▇█`).
  static String sparkline(List<int> values, {int maxBars = 14}) {
    if (values.isEmpty) return '';
    final slice = values.length <= maxBars
        ? values
        : _downsample(values, maxBars);
    final maxVal = slice.reduce(math.max);
    if (maxVal <= 0) {
      return List<String>.filled(slice.length, _sparkGlyphs.first).join();
    }
    final buf = StringBuffer();
    for (final v in slice) {
      final ratio = (v / maxVal).clamp(0.0, 1.0);
      final idx = (ratio * (_sparkGlyphs.length - 1)).round();
      buf.write(_sparkGlyphs[idx]);
    }
    return buf.toString();
  }

  static List<int> _downsample(List<int> values, int target) {
    final result = <int>[];
    final step = values.length / target;
    for (var i = 0; i < target; i++) {
      final start = (i * step).floor();
      final end = math.min(values.length, ((i + 1) * step).ceil());
      var sum = 0;
      for (var j = start; j < end; j++) {
        sum += values[j];
      }
      result.add(end > start ? (sum / (end - start)).round() : 0);
    }
    return result;
  }

  /// Renders a deterministic ASCII block meter (`[▓▓▓▓▓▓▓▓▓░░░░░░░]`).
  static String blockMeter(double progress, {int width = 16}) {
    final clamped = progress.clamp(0.0, 1.0);
    final filled = (clamped * width).round();
    final empty = math.max(0, width - filled);
    final bar = '${'▓' * filled}${'░' * empty}';
    return progress > 1.0 ? '[$bar!]' : '[$bar]';
  }

  /// Compact 4-line ASCII art logo banner for Paisa.sh onboarding & lock gate.
  static const String appAsciiBanner = '''
╭─ // UPI OFFLINE ─────────────────╮
│   █▀█ ▄▀█ █ █▀▀ ▄▀█   █▀▀ █░█    │
│   █▀▀ █▀█ █ ▄▄█ █▀█ ▄ ▄▄█ █▀█    │
╰────────────────────── > paisa.sh ╯''';
}

/// Crisp status dot (`●`) with semantic color.
class TerminalStatusDot extends StatelessWidget {
  /// Creates a [TerminalStatusDot].
  const TerminalStatusDot({
    required this.color,
    this.size = 8,
    super.key,
  });

  /// Dot fill color.
  final Color color;

  /// Dot diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Compact offline status pill (`● LOCAL`) rendered in the top bar.
class TerminalOfflineBadge extends StatelessWidget {
  /// Creates a [TerminalOfflineBadge].
  const TerminalOfflineBadge({
    this.label = 'LOCAL',
    super.key,
  });

  /// Badge text.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.positiveColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(theme.controlRadius),
        border: Border.all(
          color: theme.positiveColor.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TerminalStatusDot(color: theme.positiveColor, size: 6),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.monoStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: theme.positiveColor,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Claude Code style tool-call header line (`● Read(upi_ledger)`).
class TerminalToolHeader extends StatelessWidget {
  /// Creates a [TerminalToolHeader].
  const TerminalToolHeader({
    required this.toolName,
    this.argument,
    this.trailing,
    this.dotColor,
    super.key,
  });

  /// Tool or section name.
  final String toolName;

  /// Optional argument shown in parentheses.
  final String? argument;

  /// Optional right-aligned metadata widget.
  final Widget? trailing;

  /// Optional status dot color (defaults to [TerminalThemeData.accentColor]).
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final effectiveDot = dotColor ?? theme.accentColor;

    return Row(
      children: <Widget>[
        TerminalStatusDot(color: effectiveDot, size: 7),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text: toolName,
                  style: theme.monoStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.foregroundColor,
                  ),
                ),
                if (argument != null && argument!.isNotEmpty)
                  TextSpan(
                    text: '($argument)',
                    style: theme.monoStyle(
                      fontSize: 12,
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
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Renders one or more indented `├─` / `└─` tree output lines under an entry.
class TerminalTreeOutput extends StatelessWidget {
  /// Creates a [TerminalTreeOutput].
  const TerminalTreeOutput({
    required this.lines,
    super.key,
  });

  /// Key/value or trace lines rendered with tree branches.
  final List<({String label, String value, Color? valueColor})> lines;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    if (lines.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: theme.surfaceAltColor,
        borderRadius: BorderRadius.circular(theme.controlRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List<Widget>.generate(lines.length, (i) {
          final item = lines[i];
          final branch = i == lines.length - 1 ? '└─ ' : '├─ ';
          return Padding(
            padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  branch,
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.accentColor.withValues(alpha: 0.85),
                  ),
                ),
                Text(
                  '${item.label}: ',
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.mutedForegroundColor,
                  ),
                ),
                Expanded(
                  child: Text(
                    item.value,
                    style: theme.monoStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: item.valueColor ?? theme.foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
