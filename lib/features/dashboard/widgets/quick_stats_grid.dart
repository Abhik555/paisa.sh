import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/entities/transaction_entity.dart';

/// Compact 2x2 hairline metric grid replacing off-screen horizontal scrolling.
class QuickStatsGrid extends StatelessWidget {
  /// Creates a [QuickStatsGrid].
  const QuickStatsGrid({
    required this.stats,
    required this.indianGrouping,
    required this.compactCurrency,
    required this.masked,
    super.key,
  });

  /// Aggregated stats payload.
  final DashboardStats stats;

  /// Indian grouping toggle.
  final bool indianGrouping;

  /// Compact currency toggle.
  final bool compactCurrency;

  /// Privacy mask toggle.
  final bool masked;

  String _fmt(int paise) => CurrencyFormatter.formatPaise(
    paise,
    useIndianGrouping: indianGrouping,
    compact: compactCurrency,
    showDecimals: false,
    masked: masked,
  );

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final items = <({IconData icon, String label, String value, String? sub})>[
      (
        icon: Icons.category_outlined,
        label: 'TOP CATEGORY',
        value: stats.topCategoryName ?? '—',
        sub: stats.topCategoryPaise > 0 ? _fmt(stats.topCategoryPaise) : null,
      ),
      (
        icon: Icons.storefront_outlined,
        label: 'TOP PAYEE',
        value: stats.topPayeeName ?? '—',
        sub: stats.topPayeePaise > 0 ? _fmt(stats.topPayeePaise) : null,
      ),
      (
        icon: Icons.today_outlined,
        label: 'DAILY AVG',
        value: _fmt(stats.dailyAveragePaise),
        sub: 'per day',
      ),
      (
        icon: Icons.trending_up_rounded,
        label: 'MONTH EST',
        value: _fmt(stats.projectedMonthEndPaise),
        sub: 'projected',
      ),
    ];

    Widget buildCell(
      ({IconData icon, String label, String value, String? sub}) item,
    ) {
      return TerminalCard(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(item.icon, size: 13, color: theme.accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.monoStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: theme.mutedForegroundColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              item.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.monoStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: theme.foregroundColor,
              ),
            ),
            if (item.sub != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                item.sub!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.monoStyle(
                  fontSize: 11,
                  color: theme.mutedForegroundColor,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: buildCell(items[0])),
            const SizedBox(width: AppTokens.space8),
            Expanded(child: buildCell(items[1])),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          children: <Widget>[
            Expanded(child: buildCell(items[2])),
            const SizedBox(width: AppTokens.space8),
            Expanded(child: buildCell(items[3])),
          ],
        ),
      ],
    );
  }
}
