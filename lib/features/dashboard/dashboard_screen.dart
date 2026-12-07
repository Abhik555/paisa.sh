import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/providers/app_providers.dart';
import 'dashboard_providers.dart';
import 'widgets/dashboard_charts_card.dart';
import 'widgets/hero_spend_card.dart';
import 'widgets/quick_stats_grid.dart';

/// Main Home Dashboard styled as a Claude Code Command Ledger displaying
/// configurable boxed metrics, slash period filters, interactive charts,
/// ASCII budget meters, and expandable tool-tree recent transactions.
class DashboardScreen extends ConsumerStatefulWidget {
  /// Creates a [DashboardScreen].
  const DashboardScreen({
    required this.onOpenTransactionDetail,
    required this.onOpenAllTransactions,
    required this.onOpenSmsDebug,
    super.key,
  });

  /// Navigates to transaction detail screen.
  final ValueChanged<TransactionEntity> onOpenTransactionDetail;

  /// Navigates to full Activity tab.
  final VoidCallback onOpenAllTransactions;

  /// Navigates to SMS TestBench debug screen.
  final VoidCallback onOpenSmsDebug;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final Set<int> _expandedTxIds = <int>{};

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceControllerProvider);
    final periodState = ref.watch(dashboardPeriodProvider);
    final chartType = ref.watch(dashboardChartProvider);
    final bundleAsync = ref.watch(dashboardBundleProvider);
    final theme = TerminalTheme.of(context);

    final periodFlag = switch (periodState.period) {
      SpendingPeriod.today => '--today',
      SpendingPeriod.week => '--week',
      SpendingPeriod.month => '--month',
      SpendingPeriod.quarter => '--quarter',
      SpendingPeriod.financialYear => '--fy',
      SpendingPeriod.custom => '--custom',
    };

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'paisa.sh',
        commandArgs: theme.showPromptChrome ? periodFlag : null,
        showOfflineBadge: true,
        actions: <Widget>[
          IconButton(
            tooltip: appearance.hideAmountsByDefault
                ? 'Show amounts'
                : 'Hide amounts',
            icon: Icon(
              appearance.hideAmountsByDefault
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: theme.foregroundColor,
            ),
            onPressed: () {
              AppHaptics.selection();
              ref.read(appearanceControllerProvider.notifier).toggleHideAmounts();
            },
          ),
          IconButton(
            tooltip: 'SMS Parser TestBench',
            icon: Icon(Icons.terminal_rounded, color: theme.foregroundColor),
            onPressed: widget.onOpenSmsDebug,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: theme.accentColor,
        backgroundColor: theme.surfaceColor,
        onRefresh: () async {
          await ref.read(liveSmsServiceProvider).drainPendingAndSyncRecent();
          ref.invalidate(dashboardBundleProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space12,
            AppTokens.space16,
            AppTokens.space24,
          ),
          children: <Widget>[
            bundleAsync.when(
              skipLoadingOnReload: true,
              loading: () => _buildLoadingState(theme),
              error: (err, _) => _buildErrorState(context, theme, err),
              data: (bundle) => _buildDashboardWidgets(
                context,
                appearance,
                periodState,
                chartType,
                bundle,
                theme,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector(
    BuildContext context,
    PeriodSelectionState state,
    TerminalThemeData theme,
  ) {
    final prefix = theme.showPromptChrome ? '/' : '';
    final items = <(SpendingPeriod, String)>[
      (SpendingPeriod.today, '${prefix}today'),
      (SpendingPeriod.week, '${prefix}week'),
      (SpendingPeriod.month, '${prefix}month'),
      (SpendingPeriod.quarter, '${prefix}quarter'),
      (SpendingPeriod.financialYear, '${prefix}fy'),
      (SpendingPeriod.custom, '${prefix}custom'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((entry) {
          final period = entry.$1;
          final label = entry.$2;
          return Padding(
            padding: const EdgeInsets.only(right: AppTokens.space8),
            child: TerminalChip(
              label: label,
              selected: state.period == period,
              onTap: () async {
                if (period == SpendingPeriod.custom) {
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2018),
                    lastDate: now,
                    initialDateRange: DateTimeRange(
                      start: state.customStart ??
                          now.subtract(const Duration(days: 30)),
                      end: state.customEnd ?? now,
                    ),
                  );
                  if (picked != null) {
                    ref
                        .read(dashboardPeriodProvider.notifier)
                        .setCustomRange(picked.start, picked.end);
                  }
                } else {
                  ref.read(dashboardPeriodProvider.notifier).setPeriod(period);
                }
              },
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _buildDashboardWidgets(
    BuildContext context,
    AppearanceSettings appearance,
    PeriodSelectionState periodState,
    DashboardChartType chartType,
    DashboardBundle bundle,
    TerminalThemeData theme,
  ) {
    final sections = <Widget>[];
    var insertedPeriodStrip = false;
    final overallBudget = bundle.budgets
        .where((b) => b.categoryId == null)
        .firstOrNull ??
        bundle.budgets.firstOrNull;

    for (final widgetId in appearance.homeWidgetOrder) {
      if (appearance.hiddenHomeWidgets.contains(widgetId)) continue;
      Widget? built;
      switch (widgetId) {
        case DashboardWidgetId.heroCard:
          built = HeroSpendCard(
            stats: bundle.stats,
            dailyBuckets: bundle.dailyBuckets,
            start: bundle.start,
            end: bundle.end,
            indianGrouping: appearance.indianGrouping,
            compactCurrency: appearance.compactCurrency,
            hideAmountsByDefault: appearance.hideAmountsByDefault,
            includeCredits: appearance.includeCredits,
            monthlyBudget: overallBudget,
          );
        case DashboardWidgetId.quickStats:
          built = QuickStatsGrid(
            stats: bundle.stats,
            indianGrouping: appearance.indianGrouping,
            compactCurrency: appearance.compactCurrency,
            masked: appearance.hideAmountsByDefault,
          );
        case DashboardWidgetId.chartCard:
          built = DashboardChartsCard(
            chartType: chartType,
            onChartTypeChanged: (t) =>
                ref.read(dashboardChartProvider.notifier).setChartType(t),
            categories: bundle.categories,
            dailyBuckets: bundle.dailyBuckets,
            hourDistribution: bundle.hourDistribution,
            weekdayDistribution: bundle.weekdayDistribution,
            paletteName: appearance.chartPaletteName,
            animateCharts: appearance.animateCharts,
            indianGrouping: appearance.indianGrouping,
            masked: appearance.hideAmountsByDefault,
          );
        case DashboardWidgetId.budgetsAndInsights:
          if (bundle.budgets.isNotEmpty) {
            built = _buildBudgetStrip(context, bundle, appearance, theme);
          }
        case DashboardWidgetId.recentTransactions:
          built = _buildRecentSection(context, bundle, appearance, theme);
      }
      if (built != null) {
        sections.add(built);
        sections.add(const SizedBox(height: AppTokens.space12));
        if (widgetId == DashboardWidgetId.heroCard && !insertedPeriodStrip) {
          sections.add(_buildPeriodSelector(context, periodState, theme));
          sections.add(const SizedBox(height: AppTokens.space12));
          insertedPeriodStrip = true;
        }
      }
    }

    if (!insertedPeriodStrip) {
      sections.insert(0, _buildPeriodSelector(context, periodState, theme));
      sections.insert(1, const SizedBox(height: AppTokens.space12));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }

  Widget _buildBudgetStrip(
    BuildContext context,
    DashboardBundle bundle,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    final overall = bundle.budgets.first;
    final spentStr = CurrencyFormatter.formatPaise(
      overall.spentPaise,
      useIndianGrouping: appearance.indianGrouping,
      masked: appearance.hideAmountsByDefault,
    );
    final limitStr = CurrencyFormatter.formatPaise(
      overall.limitPaise,
      useIndianGrouping: appearance.indianGrouping,
      masked: appearance.hideAmountsByDefault,
    );

    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'BudgetCheck',
            argument: overall.categoryName ?? 'Monthly Cap',
            dotColor: overall.isExceeded100
                ? theme.negativeColor
                : (overall.isWarning80
                    ? theme.warningColor
                    : theme.positiveColor),
            trailing: Text(
              '$spentStr / $limitStr',
              style: theme.monoStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: theme.mutedForegroundColor,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalProgressBar(progress: overall.progress),
        ],
      ),
    );
  }

  Widget _buildRecentSection(
    BuildContext context,
    DashboardBundle bundle,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TerminalToolHeader(
                  toolName: 'Stream',
                  argument: 'recent_upi (${bundle.recentTransactions.length})',
                  dotColor: theme.positiveColor,
                ),
              ),
              TextButton(
                onPressed: widget.onOpenAllTransactions,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  'See All',
                  style: theme.monoStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          if (bundle.recentTransactions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space20),
              child: Center(
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 32,
                      color: theme.mutedForegroundColor,
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      'No UPI transactions detected for this period.',
                      style: theme.monoStyle(
                        fontSize: 12,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List<Widget>.generate(bundle.recentTransactions.length, (idx) {
              final tx = bundle.recentTransactions[idx];
              final isLast = idx == bundle.recentTransactions.length - 1;
              final isExpanded = _expandedTxIds.contains(tx.id);
              final isCredit = tx.type == TransactionType.credit;

              return Column(
                children: <Widget>[
                  Dismissible(
                    key: ValueKey<int>(tx.id),
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: AppTokens.space16),
                      color: theme.accentColor.withValues(alpha: 0.2),
                      child: Icon(Icons.edit_outlined, color: theme.accentColor),
                    ),
                    secondaryBackground: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: AppTokens.space16),
                      color: theme.negativeColor.withValues(alpha: 0.2),
                      child: Icon(
                        Icons.visibility_off_outlined,
                        color: theme.negativeColor,
                      ),
                    ),
                    confirmDismiss: (direction) async {
                      if (direction == DismissDirection.startToEnd) {
                        widget.onOpenTransactionDetail(tx);
                        return false;
                      }
                      return true;
                    },
                    onDismissed: (_) async {
                      final repo = ref.read(transactionRepositoryProvider);
                      await repo.setHidden(tx.id, hidden: true);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Hidden ${tx.effectivePayeeName}'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () =>
                                repo.setHidden(tx.id, hidden: false),
                          ),
                        ),
                      );
                    },
                    child: Hero(
                      tag: 'tx_hero_${tx.id}',
                      child: Material(
                        color: Colors.transparent,
                        child: TerminalListTile(
                          dense: appearance.listDensity == ListDensity.compact,
                          leading: CategoryBadge(
                            categoryName: tx.categoryName,
                            iconText: tx.categoryIcon,
                            colorValue: tx.categoryColor,
                          ),
                          title: Text(tx.effectivePayeeName),
                          subtitle: Text(
                            '${theme.showPromptChrome ? '⎿ ' : ''}${tx.bank ?? 'UPI'}'
                            '${tx.accountLast4 != null ? ' ••${tx.accountLast4}' : ''}'
                            ' · ${DateFormatter.shortDate(tx.smsTimestamp)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                CurrencyFormatter.formatPaise(
                                  isCredit ? tx.amountPaise : -tx.amountPaise,
                                  useIndianGrouping: appearance.indianGrouping,
                                  compact: appearance.compactCurrency,
                                  masked: appearance.hideAmountsByDefault,
                                  showPlusSign: isCredit,
                                ),
                                style: theme.monoStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: isCredit
                                      ? theme.positiveColor
                                      : theme.foregroundColor,
                                ),
                              ),
                              const SizedBox(width: 2),
                              IconButton(
                                tooltip: isExpanded
                                    ? 'Collapse SMS trace'
                                    : 'Inspect SMS trace',
                                iconSize: 18,
                                icon: Icon(
                                  isExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  color: theme.mutedForegroundColor,
                                ),
                                onPressed: () {
                                  AppHaptics.selection();
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedTxIds.remove(tx.id);
                                    } else {
                                      _expandedTxIds.add(tx.id);
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                          onTap: () => widget.onOpenTransactionDetail(tx),
                        ),
                      ),
                    ),
                  ),
                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.space8),
                      child: TerminalTreeOutput(
                        lines: <({String label, String value, Color? valueColor})>[
                          (
                            label: 'category',
                            value: tx.categoryName,
                            valueColor: theme.accentColor,
                          ),
                          if (tx.upiRef != null)
                            (
                              label: 'upi_ref',
                              value: tx.upiRef!,
                              valueColor: null,
                            ),
                          if (tx.payeeVpa != null)
                            (
                              label: 'vpa',
                              value: tx.payeeVpa!,
                              valueColor: null,
                            ),
                          (
                            label: 'sms',
                            value: tx.rawBody,
                            valueColor: theme.mutedForegroundColor,
                          ),
                        ],
                      ),
                    ),
                  if (!isLast) Divider(height: 1, color: theme.borderColor),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeData theme) {
    return TerminalCard(
      child: SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: theme.accentColor),
              const SizedBox(height: AppTokens.space12),
              Text(
                'Reading local ledger...',
                style: theme.monoStyle(
                  fontSize: 12,
                  color: theme.mutedForegroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    TerminalThemeData theme,
    Object err,
  ) {
    return TerminalCard(
      borderColor: theme.negativeColor.withValues(alpha: 0.65),
      backgroundColor: theme.negativeColor.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Unable to load dashboard',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            '$err',
            style: theme.monoStyle(
              fontSize: 12,
              color: theme.mutedForegroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalButton(
            label: 'Retry',
            icon: Icons.refresh_rounded,
            onPressed: () => ref.invalidate(dashboardBundleProvider),
          ),
        ],
      ),
    );
  }
}
