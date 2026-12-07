import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/providers/app_providers.dart';
import 'transactions_providers.dart';
import 'widgets/transaction_filter_sheet.dart';

/// Activity screen with 5 views (Timeline, Category, Merchant, Account,
/// Calendar), sorting, full-text search, filter chips, and density toggle.
class TransactionsScreen extends ConsumerStatefulWidget {
  /// Creates a [TransactionsScreen].
  const TransactionsScreen({
    required this.onOpenDetail,
    required this.onOpenSmsDebug,
    super.key,
  });

  /// Navigates to detail screen.
  final ValueChanged<TransactionEntity> onOpenDetail;

  /// Navigates to manual/SMS testbench screen.
  final VoidCallback onOpenSmsDebug;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 280) {
      ref.read(paginatedTransactionsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final appearance = ref.watch(appearanceControllerProvider);
    final viewMode = ref.watch(transactionViewModeProvider);
    final filter = ref.watch(transactionFilterProvider);
    final listAsync = ref.watch(paginatedTransactionsProvider);
    final metaAsync = ref.watch(transactionsMetaProvider);

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'activity',
        commandArgs: theme.showPromptChrome ? '--${viewMode.name}' : null,
        actions: <Widget>[
          IconButton(
            tooltip: appearance.listDensity == ListDensity.comfortable
                ? 'Switch to compact density'
                : 'Switch to comfortable density',
            icon: Icon(
              appearance.listDensity == ListDensity.comfortable
                  ? Icons.view_headline_rounded
                  : Icons.view_agenda_rounded,
              color: theme.foregroundColor,
            ),
            onPressed: () {
              final next = appearance.listDensity == ListDensity.comfortable
                  ? ListDensity.compact
                  : ListDensity.comfortable;
              ref
                  .read(appearanceControllerProvider.notifier)
                  .update(appearance.copyWith(listDensity: next));
            },
          ),
          IconButton(
            tooltip: 'Filter & Sort',
            icon: Icon(Icons.tune_rounded, color: theme.foregroundColor),
            onPressed: () {
              final meta = metaAsync.value;
              if (meta == null) return;
              showTerminalBottomSheet<void>(
                context: context,
                title: 'Sort, Filter & Presets',
                builder: (_) => TransactionFilterSheet(
                  initialFilter: filter,
                  categories: meta.categories,
                  banks: meta.banks,
                  accounts: meta.accounts,
                  presets: meta.presets,
                  onApply: (next) =>
                      ref.read(transactionFilterProvider.notifier).setFilter(next),
                  onSavePreset: (name, f) => ref
                      .read(categoryBudgetRepositoryProvider)
                      .saveFilterPreset(name, jsonEncode(f.toJson())),
                  onDeletePreset: (id) => ref
                      .read(categoryBudgetRepositoryProvider)
                      .deleteFilterPreset(id),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              0,
            ),
            child: Column(
              children: <Widget>[
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchCtrl,
                  builder: (context, value, _) {
                    return TerminalTextField(
                      controller: _searchCtrl,
                      hintText: 'Search payee, note, bank, or SMS text...',
                      prefixIcon: Icons.search_rounded,
                      suffix: value.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: Icon(
                                Icons.clear_rounded,
                                color: theme.mutedForegroundColor,
                                size: 18,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                ref
                                    .read(transactionFilterProvider.notifier)
                                    .setSearchQuery('');
                              },
                            )
                          : null,
                      onChanged: (q) => ref
                          .read(transactionFilterProvider.notifier)
                          .setSearchQuery(q),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.space8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <(TransactionViewMode, String, IconData)>[
                      (
                        TransactionViewMode.timeline,
                        'Timeline',
                        Icons.view_day_rounded,
                      ),
                      (
                        TransactionViewMode.category,
                        'Categories',
                        Icons.category_rounded,
                      ),
                      (
                        TransactionViewMode.merchant,
                        'Merchants',
                        Icons.store_rounded,
                      ),
                      (
                        TransactionViewMode.account,
                        'Banks',
                        Icons.account_balance_rounded,
                      ),
                      (
                        TransactionViewMode.calendar,
                        'Calendar',
                        Icons.calendar_month_rounded,
                      ),
                    ].map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(right: AppTokens.space8),
                        child: TerminalChip(
                          label: entry.$2,
                          icon: entry.$3,
                          selected: viewMode == entry.$1,
                          onTap: () => ref
                              .read(transactionViewModeProvider.notifier)
                              .setMode(entry.$1),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
                if (filter.hasActiveFilters) ...<Widget>[
                  const SizedBox(height: AppTokens.space8),
                  _buildActiveFilterChips(filter, metaAsync.value),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Expanded(
            child: TerminalTabTransition(
              child: KeyedSubtree(
                key: ValueKey<TransactionViewMode>(viewMode),
                child: switch (viewMode) {
                  TransactionViewMode.timeline =>
                    _buildTimelineView(listAsync, appearance, theme),
                  TransactionViewMode.category =>
                    _buildCategoryView(metaAsync, appearance, theme),
                  TransactionViewMode.merchant =>
                    _buildMerchantView(metaAsync, appearance, theme),
                  TransactionViewMode.account =>
                    _buildAccountView(metaAsync, appearance, theme),
                  TransactionViewMode.calendar =>
                    _buildCalendarView(metaAsync, appearance, theme),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterChips(
    TransactionFilter filter,
    TransactionsMetaBundle? meta,
  ) {
    final notifier = ref.read(transactionFilterProvider.notifier);
    final chips = <Widget>[];

    if (filter.startDate != null) {
      chips.add(
        TerminalChip(
          label: DateFormatter.shortDate(filter.startDate!),
          selected: true,
          onDelete: () => notifier.setFilter(
            filter.copyWith(clearStartDate: true, clearEndDate: true),
          ),
        ),
      );
    }
    if (filter.type != null) {
      chips.add(
        TerminalChip(
          label: filter.type!.name.toUpperCase(),
          selected: true,
          onDelete: () => notifier.setFilter(filter.copyWith(clearType: true)),
        ),
      );
    }
    for (final catId in filter.categoryIds) {
      final name = meta?.categories
              .where((c) => c.id == catId)
              .map((c) => c.name)
              .firstOrNull ??
          'Cat #$catId';
      chips.add(
        TerminalChip(
          label: name,
          selected: true,
          onDelete: () {
            final next = Set<int>.from(filter.categoryIds)..remove(catId);
            notifier.setFilter(filter.copyWith(categoryIds: next));
          },
        ),
      );
    }
    if (filter.payeeQuery != null) {
      chips.add(
        TerminalChip(
          label: filter.payeeQuery!,
          selected: true,
          onDelete: () => notifier.setFilter(filter.copyWith(clearPayee: true)),
        ),
      );
    }
    for (final bank in filter.banks) {
      chips.add(
        TerminalChip(
          label: bank,
          selected: true,
          onDelete: () {
            final next = Set<String>.from(filter.banks)..remove(bank);
            notifier.setFilter(filter.copyWith(banks: next));
          },
        ),
      );
    }
    chips.add(
      TerminalChip(
        label: 'Clear All',
        onTap: () {
          _searchCtrl.clear();
          notifier.clearAll();
        },
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: chips
              .map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: AppTokens.space8),
                  child: c,
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }

  Widget _buildTimelineView(
    AsyncValue<PaginatedTransactionsState> listAsync,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return listAsync.when(
      skipLoadingOnReload: true,
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (e, _) => Center(
        child: TerminalCard(
          margin: const EdgeInsets.all(AppTokens.space16),
          child: Text('Error loading transactions: $e'),
        ),
      ),
      data: (pageState) {
        if (pageState.items.isEmpty) {
          return Center(
            child: TerminalCard(
              margin: const EdgeInsets.all(AppTokens.space24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.inbox_rounded,
                    size: 36,
                    color: theme.mutedForegroundColor,
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Text(
                    'No matching transactions',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: theme.foregroundColor,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    'Adjust filters or paste a bank SMS in the Parser TestBench.',
                    textAlign: TextAlign.center,
                    style: theme.monoStyle(
                      fontSize: 12,
                      color: theme.mutedForegroundColor,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  TerminalButton(
                    label: 'Open SMS TestBench',
                    icon: Icons.terminal_rounded,
                    onPressed: widget.onOpenSmsDebug,
                  ),
                ],
              ),
            ),
          );
        }

        final items = pageState.items;
        final dayGroups = <({DateTime day, List<TransactionEntity> txs})>[];
        for (final tx in items) {
          final d = DateTime(
            tx.smsTimestamp.year,
            tx.smsTimestamp.month,
            tx.smsTimestamp.day,
          );
          if (dayGroups.isEmpty || dayGroups.last.day != d) {
            dayGroups.add((day: d, txs: <TransactionEntity>[tx]));
          } else {
            dayGroups.last.txs.add(tx);
          }
        }

        return ListView.builder(
          controller: _scrollCtrl,
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space4,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: dayGroups.length + (pageState.isLoadingMore ? 1 : 0),
          itemBuilder: (context, groupIndex) {
            if (groupIndex >= dayGroups.length) {
              return Padding(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: Center(
                  child: CircularProgressIndicator(color: theme.accentColor),
                ),
              );
            }
            final group = dayGroups[groupIndex];
            final dayTotal = group.txs
                .where((t) => !t.isHidden && t.type == TransactionType.debit)
                .fold<int>(0, (s, t) => s + t.amountPaise);

            return TerminalEntrance(
              delayMs: (groupIndex * 30).clamp(0, 150),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.space4,
                        AppTokens.space4,
                        AppTokens.space4,
                        AppTokens.space8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '${theme.showPromptChrome ? '├─ ' : ''}${DateFormatter.dayHeader(group.day).toUpperCase()}',
                            style: theme.monoStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: theme.mutedForegroundColor,
                              letterSpacing: 0.6,
                            ),
                          ),
                          if (dayTotal > 0)
                            Text(
                              CurrencyFormatter.formatPaise(
                                dayTotal,
                                useIndianGrouping: appearance.indianGrouping,
                                compact: appearance.compactCurrency,
                                masked: appearance.hideAmountsByDefault,
                              ),
                              style: theme.monoStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: theme.accentColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TerminalCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: AppTokens.space4,
                      ),
                      child: Column(
                        children: List<Widget>.generate(group.txs.length, (i) {
                          final tx = group.txs[i];
                          final isLast = i == group.txs.length - 1;
                          final isCredit = tx.type == TransactionType.credit;
                          return Column(
                            children: <Widget>[
                              Hero(
                                tag: 'tx_hero_${tx.id}',
                                child: Material(
                                  color: Colors.transparent,
                                  child: TerminalListTile(
                                    dense: appearance.listDensity ==
                                        ListDensity.compact,
                                    leading: CategoryBadge(
                                      categoryName: tx.categoryName,
                                      iconText: tx.categoryIcon,
                                      colorValue: tx.categoryColor,
                                    ),
                                    title: Text(tx.effectivePayeeName),
                                    subtitle: Text(
                                      '${tx.categoryName} · ${tx.bank ?? 'UPI'}'
                                      '${tx.accountLast4 != null ? ' ••${tx.accountLast4}' : ''}'
                                      ' · ${DateFormatter.timeOnly(tx.smsTimestamp)}',
                                    ),
                                    trailing: Text(
                                      CurrencyFormatter.formatPaise(
                                        isCredit
                                            ? tx.amountPaise
                                            : -tx.amountPaise,
                                        useIndianGrouping:
                                            appearance.indianGrouping,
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
                                    onTap: () => widget.onOpenDetail(tx),
                                  ),
                                ),
                              ),
                              if (!isLast)
                                Divider(height: 1, color: theme.borderColor),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryView(
    AsyncValue<TransactionsMetaBundle> metaAsync,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return metaAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (meta) {
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: meta.categoryBreakdown.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space8),
          itemBuilder: (context, index) {
            final item = meta.categoryBreakdown[index];
            return TerminalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: AppTokens.space4,
              ),
              child: TerminalListTile(
                leading: CategoryBadge(
                  categoryName: item.name,
                  iconText: item.icon,
                  colorValue: item.color,
                ),
                title: Text(item.name),
                subtitle: Text('${item.count} transactions'),
                trailing: Text(
                  CurrencyFormatter.formatPaise(
                    item.totalPaise,
                    useIndianGrouping: appearance.indianGrouping,
                    compact: appearance.compactCurrency,
                    masked: appearance.hideAmountsByDefault,
                  ),
                ),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setFilter(
                    ref.read(transactionFilterProvider).copyWith(
                      categoryIds: <int>{item.categoryId},
                    ),
                  );
                  ref
                      .read(transactionViewModeProvider.notifier)
                      .setMode(TransactionViewMode.timeline);
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMerchantView(
    AsyncValue<TransactionsMetaBundle> metaAsync,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return metaAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (meta) {
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: meta.merchantSummaries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space8),
          itemBuilder: (context, index) {
            final item = meta.merchantSummaries[index];
            return TerminalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: AppTokens.space4,
              ),
              child: TerminalListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(theme.controlRadius),
                    border: Border.all(
                      color: theme.accentColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    '#${index + 1}',
                    style: theme.monoStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.accentColor,
                    ),
                  ),
                ),
                title: Text(item.payeeName),
                subtitle: Text(
                  '${item.count} txns${item.payeeVpa != null ? ' · ${item.payeeVpa}' : ''}',
                ),
                trailing: Text(
                  CurrencyFormatter.formatPaise(
                    item.totalPaise,
                    useIndianGrouping: appearance.indianGrouping,
                    compact: appearance.compactCurrency,
                    masked: appearance.hideAmountsByDefault,
                  ),
                ),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setFilter(
                    ref.read(transactionFilterProvider).copyWith(
                      payeeQuery: item.payeeName,
                    ),
                  );
                  ref
                      .read(transactionViewModeProvider.notifier)
                      .setMode(TransactionViewMode.timeline);
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAccountView(
    AsyncValue<TransactionsMetaBundle> metaAsync,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return metaAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (meta) {
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: meta.accountSummaries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space8),
          itemBuilder: (context, index) {
            final acc = meta.accountSummaries[index];
            return TerminalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: AppTokens.space4,
              ),
              child: TerminalListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.surfaceAltColor,
                    borderRadius: BorderRadius.circular(theme.controlRadius),
                    border: Border.all(color: theme.borderColor),
                  ),
                  child: Icon(
                    Icons.account_balance_rounded,
                    color: theme.accentColor,
                    size: 18,
                  ),
                ),
                title: Text(acc.bank),
                subtitle: Text('A/c ••${acc.accountLast4} · ${acc.count} txns'),
                trailing: Text(
                  CurrencyFormatter.formatPaise(
                    acc.totalPaise,
                    useIndianGrouping: appearance.indianGrouping,
                    compact: appearance.compactCurrency,
                    masked: appearance.hideAmountsByDefault,
                  ),
                ),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setFilter(
                    ref.read(transactionFilterProvider).copyWith(
                      banks: <String>{acc.bank},
                    ),
                  );
                  ref
                      .read(transactionViewModeProvider.notifier)
                      .setMode(TransactionViewMode.timeline);
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCalendarView(
    AsyncValue<TransactionsMetaBundle> metaAsync,
    AppearanceSettings appearance,
    TerminalThemeData theme,
  ) {
    return metaAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (meta) {
        final daysInMonth =
            DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
        final firstWeekdayOffset =
            DateTime(_calendarMonth.year, _calendarMonth.month).weekday - 1;
        final byDay = <int, DailySpendBucket>{
          for (final b in meta.dailyBuckets)
            if (b.day.year == _calendarMonth.year &&
                b.day.month == _calendarMonth.month)
              b.day.day: b,
        };

        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: <Widget>[
            TerminalCard(
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Previous month',
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          color: theme.foregroundColor,
                        ),
                        onPressed: () => setState(
                          () => _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month - 1,
                          ),
                        ),
                      ),
                      Text(
                        DateFormatter.monthYear(_calendarMonth).toUpperCase(),
                        style: theme.monoStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: theme.foregroundColor,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          color: theme.foregroundColor,
                        ),
                        onPressed: () => setState(
                          () => _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month + 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: firstWeekdayOffset + daysInMonth,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: 0.9,
                    ),
                    itemBuilder: (context, idx) {
                      if (idx < firstWeekdayOffset) {
                        return const SizedBox.shrink();
                      }
                      final day = idx - firstWeekdayOffset + 1;
                      final bucket = byDay[day];
                      final hasSpend = bucket != null && bucket.totalPaise > 0;
                      return GestureDetector(
                        onTap: () {
                          final start = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month,
                            day,
                          );
                          final end = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month,
                            day,
                            23,
                            59,
                            59,
                          );
                          ref
                              .read(transactionFilterProvider.notifier)
                              .setFilter(
                                ref
                                    .read(transactionFilterProvider)
                                    .copyWith(startDate: start, endDate: end),
                              );
                          ref
                              .read(transactionViewModeProvider.notifier)
                              .setMode(TransactionViewMode.timeline);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              theme.borderStyle == TerminalBorderStyle.sharpGrid
                                  ? 0
                                  : 6,
                            ),
                            color: hasSpend
                                ? theme.accentColor.withValues(alpha: 0.18)
                                : theme.surfaceAltColor,
                            border: Border.all(
                              color: hasSpend
                                  ? theme.accentColor.withValues(alpha: 0.65)
                                  : theme.borderColor,
                            ),
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                '$day',
                                style: theme.monoStyle(
                                  color: theme.foregroundColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              if (hasSpend)
                                Text(
                                  CurrencyFormatter.formatPaise(
                                    bucket.totalPaise,
                                    compact: true,
                                    masked: appearance.hideAmountsByDefault,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.monoStyle(
                                    color: theme.accentColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
