import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/appearance_settings.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/providers/app_providers.dart';

/// Holds active view mode for the Transactions screen.
class TransactionViewModeNotifier extends Notifier<TransactionViewMode> {
  @override
  TransactionViewMode build() => TransactionViewMode.timeline;

  /// Switches to [mode].
  void setMode(TransactionViewMode mode) => state = mode;
}

/// Provider for the active Transactions screen grouping view mode.
final transactionViewModeProvider =
    NotifierProvider<TransactionViewModeNotifier, TransactionViewMode>(
      TransactionViewModeNotifier.new,
    );

/// Holds active sorting and filtering state.
class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  /// Replaces the entire filter.
  void setFilter(TransactionFilter filter) => state = filter;

  /// Updates search query text.
  void setSearchQuery(String query) {
    state = state.copyWith(
      searchQuery: query.trim().isEmpty ? null : query,
      clearSearch: query.trim().isEmpty,
    );
  }

  /// Updates sort order.
  void setSort(TransactionSort sort) {
    state = state.copyWith(sort: sort);
  }

  /// Resets all filters while keeping sort.
  void clearAll() {
    state = TransactionFilter(sort: state.sort);
  }
}

/// Provider for active transaction filter/sort criteria.
final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
      TransactionFilterNotifier.new,
    );

/// Paginated state for smooth 10,000+ transaction scrolling.
class PaginatedTransactionsState {
  /// Creates a [PaginatedTransactionsState].
  const PaginatedTransactionsState({
    required this.items,
    required this.hasMore,
    required this.isLoadingMore,
  });

  /// Loaded transaction slice.
  final List<TransactionEntity> items;

  /// Whether more pages exist in SQLite.
  final bool hasMore;

  /// Whether next page fetch is in progress.
  final bool isLoadingMore;
}

/// Async paginated list notifier listening to filter and DB mutations.
class PaginatedTransactionsNotifier
    extends AsyncNotifier<PaginatedTransactionsState> {
  @override
  Future<PaginatedTransactionsState> build() async {
    ref.watch(dataMutationProvider);
    final filter = ref.watch(transactionFilterProvider);
    final repo = ref.watch(transactionRepositoryProvider);
    final page = await repo.queryTransactions(
      filter: filter,
      limit: AppConstants.transactionPageSize,
    );
    return PaginatedTransactionsState(
      items: page,
      hasMore: page.length >= AppConstants.transactionPageSize,
      isLoadingMore: false,
    );
  }

  /// Appends the next page of 50 transactions.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(
      PaginatedTransactionsState(
        items: current.items,
        hasMore: current.hasMore,
        isLoadingMore: true,
      ),
    );

    final filter = ref.read(transactionFilterProvider);
    final repo = ref.read(transactionRepositoryProvider);
    final nextPage = await repo.queryTransactions(
      filter: filter,
      limit: AppConstants.transactionPageSize,
      offset: current.items.length,
    );

    state = AsyncData(
      PaginatedTransactionsState(
        items: <TransactionEntity>[...current.items, ...nextPage],
        hasMore: nextPage.length >= AppConstants.transactionPageSize,
        isLoadingMore: false,
      ),
    );
  }
}

/// Provider exposing paginated transactions.
final paginatedTransactionsProvider = AsyncNotifierProvider<
  PaginatedTransactionsNotifier,
  PaginatedTransactionsState
>(PaginatedTransactionsNotifier.new);

/// Metadata and grouped summaries used by Category/Merchant/Account/Calendar
/// views and the Filter Bottom Sheet.
class TransactionsMetaBundle {
  /// Creates a [TransactionsMetaBundle].
  const TransactionsMetaBundle({
    required this.categories,
    required this.banks,
    required this.accounts,
    required this.presets,
    required this.categoryBreakdown,
    required this.merchantSummaries,
    required this.accountSummaries,
    required this.dailyBuckets,
  });

  /// All categories.
  final List<CategoryEntity> categories;

  /// Distinct bank names in DB.
  final List<String> banks;

  /// Distinct account last-4 suffixes in DB.
  final List<String> accounts;

  /// Saved filter presets.
  final List<FilterPresetEntity> presets;

  /// Grouped category totals.
  final List<CategorySpend> categoryBreakdown;

  /// Ranked merchant totals.
  final List<MerchantSpendSummary> merchantSummaries;

  /// Bank/account totals.
  final List<AccountSpendSummary> accountSummaries;

  /// Daily totals for calendar view.
  final List<DailySpendBucket> dailyBuckets;
}

/// Loads grouped views & filter metadata reactively.
final transactionsMetaProvider = FutureProvider<TransactionsMetaBundle>((
  ref,
) async {
  ref.watch(dataMutationProvider);
  final filter = ref.watch(transactionFilterProvider);
  final txRepo = ref.watch(transactionRepositoryProvider);
  final catRepo = ref.watch(categoryBudgetRepositoryProvider);

  final start = filter.startDate ?? DateTime(2015);
  final end =
      filter.endDate ?? DateTime.now().add(const Duration(days: 1));

  final categories = await catRepo.listCategories();
  final banks = await txRepo.listDistinctBanks();
  final accounts = await txRepo.listDistinctAccounts();
  final presets = await catRepo.listFilterPresets();
  final categoryBreakdown = await txRepo.fetchCategoryBreakdown(
    start: start,
    end: end,
  );
  final merchantSummaries = await txRepo.fetchMerchantSummaries(
    start: filter.startDate,
    end: filter.endDate,
  );
  final accountSummaries = await txRepo.fetchAccountSummaries(
    start: filter.startDate,
    end: filter.endDate,
  );
  final dailyBuckets = await txRepo.fetchDailyBuckets(
    start: DateTime(DateTime.now().year, DateTime.now().month - 2),
    end: DateTime.now().add(const Duration(days: 1)),
  );

  return TransactionsMetaBundle(
    categories: categories,
    banks: banks,
    accounts: accounts,
    presets: presets,
    categoryBreakdown: categoryBreakdown,
    merchantSummaries: merchantSummaries,
    accountSummaries: accountSummaries,
    dailyBuckets: dailyBuckets,
  );
});
