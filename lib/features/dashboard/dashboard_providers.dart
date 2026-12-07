import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_formatter.dart';
import '../../domain/entities/appearance_settings.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/providers/app_providers.dart';

/// Selected period filter state on the Dashboard.
class PeriodSelectionState {
  /// Creates a [PeriodSelectionState].
  const PeriodSelectionState({
    required this.period,
    this.customStart,
    this.customEnd,
  });

  /// Active period mode.
  final SpendingPeriod period;

  /// Optional custom range start.
  final DateTime? customStart;

  /// Optional custom range end.
  final DateTime? customEnd;
}

/// Manages active dashboard period selection.
class DashboardPeriodNotifier extends Notifier<PeriodSelectionState> {
  @override
  PeriodSelectionState build() {
    final defaultPeriod = ref.watch(
      appearanceControllerProvider.select((s) => s.defaultPeriod),
    );
    return PeriodSelectionState(period: defaultPeriod);
  }

  /// Switches to a preset period.
  void setPeriod(SpendingPeriod period) {
    state = PeriodSelectionState(
      period: period,
      customStart: state.customStart,
      customEnd: state.customEnd,
    );
  }

  /// Sets a custom date range.
  void setCustomRange(DateTime start, DateTime end) {
    state = PeriodSelectionState(
      period: SpendingPeriod.custom,
      customStart: start,
      customEnd: end,
    );
  }
}

/// Provider for dashboard period selection.
final dashboardPeriodProvider =
    NotifierProvider<DashboardPeriodNotifier, PeriodSelectionState>(
      DashboardPeriodNotifier.new,
    );

/// Manages the active interactive chart mode on the Dashboard.
class DashboardChartNotifier extends Notifier<DashboardChartType> {
  @override
  DashboardChartType build() {
    return ref.watch(
      appearanceControllerProvider.select((s) => s.defaultChartType),
    );
  }

  /// Selects a chart type.
  void setChartType(DashboardChartType type) => state = type;
}

/// Provider for active dashboard chart type.
final dashboardChartProvider =
    NotifierProvider<DashboardChartNotifier, DashboardChartType>(
      DashboardChartNotifier.new,
    );

/// Aggregated payload rendered by the Dashboard screen.
class DashboardBundle {
  /// Creates a [DashboardBundle].
  const DashboardBundle({
    required this.start,
    required this.end,
    required this.stats,
    required this.categories,
    required this.dailyBuckets,
    required this.hourDistribution,
    required this.weekdayDistribution,
    required this.recentTransactions,
    required this.budgets,
  });

  /// Resolved window start.
  final DateTime start;

  /// Resolved window end.
  final DateTime end;

  /// SQL-aggregated quick stats & totals.
  final DashboardStats stats;

  /// Category spend breakdown.
  final List<CategorySpend> categories;

  /// Daily spend buckets.
  final List<DailySpendBucket> dailyBuckets;

  /// Hour-of-day spend totals (`0..23`).
  final Map<int, int> hourDistribution;

  /// Weekday spend totals (`0=Sun..6=Sat`).
  final Map<int, int> weekdayDistribution;

  /// Recent transactions inside the selected period.
  final List<TransactionEntity> recentTransactions;

  /// Current month budgets with spending progress.
  final List<BudgetEntity> budgets;
}

/// Loads all SQL-aggregated dashboard data reactively on period or DB changes.
final dashboardBundleProvider = FutureProvider<DashboardBundle>((ref) async {
  ref.watch(dataMutationProvider);
  final appearance = ref.watch(appearanceControllerProvider);
  final periodState = ref.watch(dashboardPeriodProvider);

  final resolved = DateFormatter.resolvePeriod(
    periodState.period,
    weekStartDay: appearance.weekStartDay,
    fyStartMonth: appearance.fyStartMonth,
    customStart: periodState.customStart,
    customEnd: periodState.customEnd,
  );

  final txRepo = ref.watch(transactionRepositoryProvider);
  final catRepo = ref.watch(categoryBudgetRepositoryProvider);

  final statsFuture = txRepo.fetchDashboardStats(
    start: resolved.start,
    end: resolved.end,
  );
  final catsFuture = txRepo.fetchCategoryBreakdown(
    start: resolved.start,
    end: resolved.end,
  );
  final dailyFuture = txRepo.fetchDailyBuckets(
    start: resolved.start,
    end: resolved.end,
  );
  final hourFuture = txRepo.fetchHourDistribution(
    start: resolved.start,
    end: resolved.end,
  );
  final weekdayFuture = txRepo.fetchWeekdayDistribution(
    start: resolved.start,
    end: resolved.end,
  );
  final recentFuture = txRepo.queryTransactions(
    filter: TransactionFilter(
      startDate: resolved.start,
      endDate: resolved.end,
      type: appearance.includeCredits ? null : TransactionType.debit,
    ),
    limit: 12,
  );
  final budgetsFuture = catRepo.listBudgetsWithSpend();

  final stats = await statsFuture;
  final cats = await catsFuture;
  final daily = await dailyFuture;
  final hours = await hourFuture;
  final weekdays = await weekdayFuture;
  final recent = await recentFuture;
  final budgets = await budgetsFuture;

  return DashboardBundle(
    start: resolved.start,
    end: resolved.end,
    stats: stats,
    categories: cats,
    dailyBuckets: daily,
    hourDistribution: hours,
    weekdayDistribution: weekdays,
    recentTransactions: recent,
    budgets: budgets,
  );
});
