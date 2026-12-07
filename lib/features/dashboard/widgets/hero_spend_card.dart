import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';

/// Claude Code Command Ledger Hero Card (`● Read(upi_ledger)`) displaying
/// rolling tabular rupee total, ASCII block sparkline / curve, optional
/// inline monthly budget capacity meter, delta tags, and 3-column footer.
class HeroSpendCard extends StatefulWidget {
  /// Creates a [HeroSpendCard].
  const HeroSpendCard({
    required this.stats,
    required this.dailyBuckets,
    required this.start,
    required this.end,
    required this.indianGrouping,
    required this.compactCurrency,
    required this.hideAmountsByDefault,
    required this.includeCredits,
    this.monthlyBudget,
    super.key,
  });

  /// Optional monthly overall budget rendered inside the hero readout.
  final BudgetEntity? monthlyBudget;

  /// Aggregated stats for the active window.
  final DashboardStats stats;

  /// Daily spend buckets powering the sparkline.
  final List<DailySpendBucket> dailyBuckets;

  /// Window start.
  final DateTime start;

  /// Window end.
  final DateTime end;

  /// Indian Lakh/Crore digit grouping flag.
  final bool indianGrouping;

  /// Compact notation flag.
  final bool compactCurrency;

  /// Masks amount until tapped when `true`.
  final bool hideAmountsByDefault;

  /// Displays incoming credits pill when `true`.
  final bool includeCredits;

  @override
  State<HeroSpendCard> createState() => _HeroSpendCardState();
}

class _HeroSpendCardState extends State<HeroSpendCard> {
  bool _temporarilyRevealed = false;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final masked = widget.hideAmountsByDefault && !_temporarilyRevealed;
    final delta = widget.stats.percentDeltaVsPrevious;
    final spots = _buildSparklineSpots();
    final asciiSpark = TerminalAscii.sparkline(
      widget.dailyBuckets.map((b) => b.totalPaise).toList(growable: false),
      maxBars: 18,
    );

    String fmtStat(int paise) => CurrencyFormatter.formatPaise(
      paise,
      useIndianGrouping: widget.indianGrouping,
      compact: widget.compactCurrency,
      showDecimals: false,
      masked: masked,
    );

    return TerminalCard(
      highlighted: true,
      onTap: widget.hideAmountsByDefault
          ? () => setState(() => _temporarilyRevealed = !_temporarilyRevealed)
          : null,
      semanticLabel: widget.hideAmountsByDefault
          ? (masked ? 'Tap to reveal spend total' : 'Tap to mask spend total')
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'Read',
            argument:
                'upi_ledger · ${DateFormatter.shortDate(widget.start)}–${DateFormatter.shortDate(widget.end)}',
            trailing: widget.hideAmountsByDefault
                ? Icon(
                    masked
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                    color: theme.mutedForegroundColor,
                  )
                : null,
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TweenAnimationBuilder<int>(
                      tween: IntTween(
                        begin: 0,
                        end: widget.stats.totalDebitPaise,
                      ),
                      duration: theme.reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 360),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedPaise, _) {
                        final formatted = CurrencyFormatter.formatPaise(
                          animatedPaise,
                          useIndianGrouping: widget.indianGrouping,
                          compact: widget.compactCurrency,
                          masked: masked,
                        );
                        return _buildMonospaceAmount(
                          context,
                          theme,
                          formatted,
                        );
                      },
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Wrap(
                      spacing: AppTokens.space8,
                      runSpacing: AppTokens.space4,
                      children: <Widget>[
                        if (delta != null) _DeltaTag(deltaPercent: delta),
                        if (widget.includeCredits &&
                            widget.stats.totalCreditPaise > 0)
                          _CreditTag(
                            amountText: CurrencyFormatter.formatPaise(
                              widget.stats.totalCreditPaise,
                              useIndianGrouping: widget.indianGrouping,
                              compact: true,
                              masked: masked,
                              showPlusSign: true,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (spots.length >= 2 && !theme.asciiChartsEnabled) ...<Widget>[
                const SizedBox(width: AppTokens.space12),
                SizedBox(
                  width: 96,
                  height: 48,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      borderData: FlBorderData(show: false),
                      lineTouchData: const LineTouchData(enabled: false),
                      lineBarsData: <LineChartBarData>[
                        LineChartBarData(
                          spots: spots,
                          isCurved: false,
                          color: theme.accentColor,
                          barWidth: 2,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: theme.accentColor.withValues(alpha: 0.14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (theme.asciiChartsEnabled && asciiSpark.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppTokens.space12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: theme.surfaceAltColor,
                borderRadius: BorderRadius.circular(theme.controlRadius),
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    'TREND ',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.mutedForegroundColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        asciiSpark,
                        style: theme.monoStyle(
                          fontSize: 15,
                          color: theme.accentColor,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (widget.monthlyBudget != null) ...<Widget>[
            const SizedBox(height: AppTokens.space8),
            TerminalProgressBar(progress: widget.monthlyBudget!.progress),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'SPENT ${CurrencyFormatter.formatPaise(widget.monthlyBudget!.spentPaise, useIndianGrouping: widget.indianGrouping, masked: masked)}',
                  style: theme.monoStyle(
                    fontSize: 10.5,
                    color: theme.mutedForegroundColor,
                  ),
                ),
                Text(
                  'CAP ${CurrencyFormatter.formatPaise(widget.monthlyBudget!.limitPaise, useIndianGrouping: widget.indianGrouping, masked: masked)}',
                  style: theme.monoStyle(
                    fontSize: 10.5,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppTokens.space12),
          Divider(height: 1, color: theme.borderColor),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: <Widget>[
              _HeroFooterStat(
                label: 'Transactions',
                value: '${widget.stats.transactionCount}',
              ),
              _HeroFooterStat(
                label: 'Average',
                value: fmtStat(widget.stats.averagePaise),
              ),
              _HeroFooterStat(
                label: 'Peak Spend',
                value: fmtStat(widget.stats.highestPaise),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonospaceAmount(
    BuildContext context,
    TerminalThemeData theme,
    String formatted,
  ) {
    final dotIndex = formatted.lastIndexOf('.');
    if (dotIndex > 0 && !widget.compactCurrency && !formatted.contains('•')) {
      final whole = formatted.substring(0, dotIndex);
      final frac = formatted.substring(dotIndex);
      return Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: whole,
              style: theme.monoStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: theme.foregroundColor,
                letterSpacing: -0.8,
              ),
            ),
            TextSpan(
              text: frac,
              style: theme.monoStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: theme.mutedForegroundColor,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(
      formatted,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.monoStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: theme.foregroundColor,
        letterSpacing: -0.8,
      ),
    );
  }

  List<FlSpot> _buildSparklineSpots() {
    if (widget.dailyBuckets.isEmpty) return const <FlSpot>[];
    if (widget.dailyBuckets.length == 1) {
      final v = widget.dailyBuckets.first.totalPaise / 100.0;
      return <FlSpot>[FlSpot(0, v), FlSpot(1, v)];
    }
    return List<FlSpot>.generate(
      widget.dailyBuckets.length,
      (i) => FlSpot(
        i.toDouble(),
        widget.dailyBuckets[i].totalPaise / 100.0,
      ),
      growable: false,
    );
  }
}

class _HeroFooterStat extends StatelessWidget {
  const _HeroFooterStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.monoStyle(
              fontSize: 10.5,
              color: theme.mutedForegroundColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.monoStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaTag extends StatelessWidget {
  const _DeltaTag({required this.deltaPercent});

  final double deltaPercent;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final isUp = deltaPercent > 0;
    final color = isUp ? theme.negativeColor : theme.positiveColor;
    final arrow = isUp ? '▲' : '▼';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(theme.controlRadius),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$arrow ${deltaPercent.abs().toStringAsFixed(1)}% vs prev',
        style: theme.monoStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _CreditTag extends StatelessWidget {
  const _CreditTag({required this.amountText});

  final String amountText;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final color = theme.positiveColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(theme.controlRadius),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        'IN $amountText',
        style: theme.monoStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
