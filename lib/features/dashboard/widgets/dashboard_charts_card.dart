import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../domain/entities/transaction_entity.dart';

/// Interactive switchable chart panel supporting Bar, Donut, Trend Line,
/// Heatmap Calendar, Hour-of-Day, and Weekday distributions.
class DashboardChartsCard extends StatefulWidget {
  /// Creates a [DashboardChartsCard].
  const DashboardChartsCard({
    required this.chartType,
    required this.onChartTypeChanged,
    required this.categories,
    required this.dailyBuckets,
    required this.hourDistribution,
    required this.weekdayDistribution,
    required this.paletteName,
    required this.animateCharts,
    required this.indianGrouping,
    required this.masked,
    super.key,
  });

  /// Active chart type.
  final DashboardChartType chartType;

  /// Callback when user switches chart type.
  final ValueChanged<DashboardChartType> onChartTypeChanged;

  /// Category breakdown.
  final List<CategorySpend> categories;

  /// Daily spending buckets.
  final List<DailySpendBucket> dailyBuckets;

  /// Hour-of-day totals (`0..23`).
  final Map<int, int> hourDistribution;

  /// Weekday totals (`0=Sun..6=Sat`).
  final Map<int, int> weekdayDistribution;

  /// Active palette name from [AppTokens.chartPalettes].
  final String paletteName;

  /// Enables chart transition animations.
  final bool animateCharts;

  /// Indian number formatting toggle.
  final bool indianGrouping;

  /// Privacy amount masking toggle.
  final bool masked;

  @override
  State<DashboardChartsCard> createState() => _DashboardChartsCardState();
}

class _DashboardChartsCardState extends State<DashboardChartsCard> {
  int _touchedPieIndex = -1;
  DailySpendBucket? _selectedHeatmapBucket;

  List<Color> get _palette => AppTokens.resolveChartPalette(widget.paletteName);

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final animDuration = (widget.animateCharts && !theme.reduceMotion)
        ? const Duration(milliseconds: 240)
        : Duration.zero;

    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'Plot',
            argument: widget.chartType.name,
          ),
          const SizedBox(height: AppTokens.space12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _chartChip('Bar', Icons.bar_chart_rounded, DashboardChartType.bar),
                _chartChip(
                  'Categories',
                  Icons.donut_large_rounded,
                  DashboardChartType.donut,
                ),
                _chartChip(
                  'Trend',
                  Icons.show_chart_rounded,
                  DashboardChartType.trendLine,
                ),
                _chartChip(
                  'Heatmap',
                  Icons.grid_on_rounded,
                  DashboardChartType.heatmap,
                ),
                _chartChip(
                  'Hours',
                  Icons.schedule_rounded,
                  DashboardChartType.hourOfDay,
                ),
                _chartChip(
                  'Weekdays',
                  Icons.calendar_view_week_rounded,
                  DashboardChartType.weekday,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          AnimatedSwitcher(
            duration: animDuration,
            child: KeyedSubtree(
              key: ValueKey<DashboardChartType>(widget.chartType),
              child: _buildChartBody(context, theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartChip(String label, IconData icon, DashboardChartType type) {
    return Padding(
      padding: const EdgeInsets.only(right: AppTokens.space8),
      child: TerminalChip(
        label: label,
        icon: icon,
        selected: widget.chartType == type,
        onTap: () => widget.onChartTypeChanged(type),
      ),
    );
  }

  Widget _buildChartBody(BuildContext context, TerminalThemeData theme) {
    if (widget.dailyBuckets.isEmpty && widget.categories.isEmpty) {
      return SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'No spending data in this period yet.',
            style: theme.monoStyle(
              fontSize: 12.5,
              color: theme.mutedForegroundColor,
            ),
          ),
        ),
      );
    }

    switch (widget.chartType) {
      case DashboardChartType.bar:
        return _buildDailyBarChart(theme);
      case DashboardChartType.donut:
        return _buildCategoryDonut(context, theme);
      case DashboardChartType.trendLine:
        return _buildTrendLineChart(theme);
      case DashboardChartType.heatmap:
        return _buildHeatmapCalendar(context, theme);
      case DashboardChartType.hourOfDay:
        return _buildHourChart(theme);
      case DashboardChartType.weekday:
        return _buildWeekdayChart(theme);
    }
  }

  Widget _buildDailyBarChart(TerminalThemeData theme) {
    final buckets = widget.dailyBuckets.length > 14
        ? widget.dailyBuckets.sublist(widget.dailyBuckets.length - 14)
        : widget.dailyBuckets;
    final barColor = _palette.first;

    return SizedBox(
      height: 205,
      child: BarChart(
        BarChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: theme.borderColor,
              strokeWidth: 0.8,
              dashArray: <int>[4, 4],
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: theme.borderColor, width: 1),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (v, _) => Text(
                  CurrencyFormatter.formatPaise(
                    (v * 100).round(),
                    compact: true,
                    masked: widget.masked,
                  ),
                  style: theme.monoStyle(
                    fontSize: 10,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  if (buckets.length > 7 && idx % 2 != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${buckets[idx].day.day}',
                      style: theme.monoStyle(
                        fontSize: 10,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => theme.surfaceAltColor,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final b = buckets[group.x];
                return BarTooltipItem(
                  '${DateFormatter.shortDate(b.day)}\n${CurrencyFormatter.formatPaise(b.totalPaise, useIndianGrouping: widget.indianGrouping, masked: widget.masked)}',
                  theme.monoStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: theme.foregroundColor,
                  ),
                );
              },
            ),
          ),
          barGroups: List<BarChartGroupData>.generate(buckets.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: buckets[i].totalPaise / 100.0,
                  width: buckets.length > 10 ? 12 : 18,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(
                      theme.borderStyle == TerminalBorderStyle.sharpGrid ? 0 : 3,
                    ),
                  ),
                  color: barColor,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCategoryDonut(BuildContext context, TerminalThemeData theme) {
    final total = widget.categories.fold<int>(
      0,
      (sum, item) => sum + item.totalPaise,
    );
    return Column(
      children: <Widget>[
        SizedBox(
          height: 196,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 52,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            response == null ||
                            response.touchedSection == null) {
                          _touchedPieIndex = -1;
                        } else {
                          _touchedPieIndex =
                              response.touchedSection!.touchedSectionIndex;
                        }
                      });
                    },
                  ),
                  sections: List<PieChartSectionData>.generate(
                    widget.categories.length,
                    (i) {
                      final c = widget.categories[i];
                      final isTouched = i == _touchedPieIndex;
                      final pct = total <= 0 ? 0 : (c.totalPaise / total) * 100;
                      final sliceColor = _palette[i % _palette.length];
                      final labelColor = sliceColor.computeLuminance() > 0.179
                          ? const Color(0xFF111318)
                          : Colors.white;
                      return PieChartSectionData(
                        value: c.totalPaise.toDouble(),
                        color: sliceColor,
                        radius: isTouched ? 46 : 36,
                        title: pct >= 8 ? '${pct.round()}%' : '',
                        titleStyle: theme.monoStyle(
                          color: labelColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _touchedPieIndex >= 0 &&
                            _touchedPieIndex < widget.categories.length
                        ? widget.categories[_touchedPieIndex].name
                        : 'TOTAL',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.mutedForegroundColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.formatPaise(
                      _touchedPieIndex >= 0 &&
                              _touchedPieIndex < widget.categories.length
                          ? widget.categories[_touchedPieIndex].totalPaise
                          : total,
                      useIndianGrouping: widget.indianGrouping,
                      compact: true,
                      masked: widget.masked,
                    ),
                    style: theme.monoStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.foregroundColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: List<Widget>.generate(widget.categories.length, (i) {
            final c = widget.categories[i];
            final color = _palette[i % _palette.length];
            final pct = total <= 0 ? 0 : ((c.totalPaise / total) * 100).round();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: theme.surfaceAltColor,
                borderRadius: BorderRadius.circular(theme.controlRadius),
                border: Border.all(color: theme.borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    CategoryBadge.iconForCategory(c.name),
                    size: 13,
                    color: color,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${c.name} $pct%',
                    style: theme.monoStyle(
                      fontSize: 11,
                      color: theme.foregroundColor,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTrendLineChart(TerminalThemeData theme) {
    final buckets = widget.dailyBuckets;
    if (buckets.isEmpty) return const SizedBox(height: 180);

    final lineColor = _palette.first;
    final spots = List<FlSpot>.generate(
      buckets.length,
      (i) => FlSpot(i.toDouble(), buckets[i].totalPaise / 100.0),
      growable: false,
    );

    return SizedBox(
      height: 205,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: theme.borderColor,
              strokeWidth: 0.8,
              dashArray: <int>[4, 4],
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: theme.borderColor, width: 1),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (v, _) => Text(
                  CurrencyFormatter.formatPaise(
                    (v * 100).round(),
                    compact: true,
                    masked: widget.masked,
                  ),
                  style: theme.monoStyle(
                    fontSize: 10,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            LineChartBarData(
              spots: spots,
              isCurved: false,
              color: lineColor,
              barWidth: 2.5,
              dotData: FlDotData(show: spots.length <= 15),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatmapCalendar(BuildContext context, TerminalThemeData theme) {
    final map = <String, DailySpendBucket>{
      for (final b in widget.dailyBuckets)
        '${b.day.year}-${b.day.month}-${b.day.day}': b,
    };
    final maxPaise = widget.dailyBuckets.fold<int>(
      1,
      (m, b) => b.totalPaise > m ? b.totalPaise : m,
    );
    final today = DateTime.now();
    final days = List<DateTime>.generate(
      84,
      (i) => DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 83 - i)),
      growable: false,
    );
    final baseAccent = _palette.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: days.map((d) {
            final key = '${d.year}-${d.month}-${d.day}';
            final bucket = map[key];
            final ratio =
                bucket == null ? 0.0 : (bucket.totalPaise / maxPaise).clamp(0.0, 1.0);
            final cellColor = ratio == 0
                ? theme.surfaceAltColor
                : baseAccent.withValues(alpha: 0.25 + ratio * 0.75);
            return GestureDetector(
              onTap: () => setState(
                () => _selectedHeatmapBucket =
                    bucket ?? DailySpendBucket(day: d, totalPaise: 0, count: 0),
              ),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: cellColor,
                  borderRadius: BorderRadius.circular(
                    theme.borderStyle == TerminalBorderStyle.sharpGrid ? 0 : 4,
                  ),
                  border: Border.all(
                    color: ratio > 0
                        ? baseAccent.withValues(alpha: 0.55)
                        : theme.borderColor,
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AppTokens.space12),
        if (_selectedHeatmapBucket != null)
          TerminalTreeOutput(
            lines: <({String label, String value, Color? valueColor})>[
              (
                label: DateFormatter.fullDate(_selectedHeatmapBucket!.day),
                value:
                    '${CurrencyFormatter.formatPaise(_selectedHeatmapBucket!.totalPaise, useIndianGrouping: widget.indianGrouping, masked: widget.masked)} (${_selectedHeatmapBucket!.count} txns)',
                valueColor: theme.accentColor,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildHourChart(TerminalThemeData theme) {
    final barColor = _palette[1 % _palette.length];
    return SizedBox(
      height: 196,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: theme.borderColor, width: 1),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final h = v.toInt();
                  if (h % 4 != 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${h.toString().padLeft(2, '0')}h',
                      style: theme.monoStyle(
                        fontSize: 10,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List<BarChartGroupData>.generate(24, (h) {
            final paise = widget.hourDistribution[h] ?? 0;
            return BarChartGroupData(
              x: h,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: paise / 100.0,
                  width: 8,
                  color: barColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(
                      theme.borderStyle == TerminalBorderStyle.sharpGrid ? 0 : 2,
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildWeekdayChart(TerminalThemeData theme) {
    const labels = <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final barColor = _palette[2 % _palette.length];
    return SizedBox(
      height: 196,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: theme.borderColor, width: 1),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx > 6) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      labels[idx],
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List<BarChartGroupData>.generate(7, (wd) {
            final paise = widget.weekdayDistribution[wd] ?? 0;
            return BarChartGroupData(
              x: wd,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: paise / 100.0,
                  width: 18,
                  color: barColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(
                      theme.borderStyle == TerminalBorderStyle.sharpGrid ? 0 : 3,
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
