import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/providers/app_providers.dart';
import '../../domain/usecases/insights_and_recurring_engine.dart';

/// Cached monthly budgets provider watching DB mutations.
final budgetsListProvider = FutureProvider<List<BudgetEntity>>((ref) {
  ref.watch(dataMutationProvider);
  return ref.watch(categoryBudgetRepositoryProvider).listBudgetsWithSpend();
});

/// Cached month-over-month insights and recurring payments provider.
final insightsAndRecurringProvider = FutureProvider<
    ({
      List<SpendingInsight> insights,
      List<RecurringPaymentEntity> recurring,
    })>((ref) async {
  ref.watch(dataMutationProvider);
  final indianGrouping = ref.watch(
    appearanceControllerProvider.select((s) => s.indianGrouping),
  );
  final txRepo = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final curStart = DateTime(now.year, now.month);
  final curEnd = now;
  final prevStart = DateTime(now.year, now.month - 1);
  final prevEnd = DateTime(now.year, now.month, 0, 23, 59, 59);

  final curCats = await txRepo.fetchCategoryBreakdown(
    start: curStart,
    end: curEnd,
  );
  final prevCats = await txRepo.fetchCategoryBreakdown(
    start: prevStart,
    end: prevEnd,
  );
  final weekdays = await txRepo.fetchWeekdayDistribution(
    start: curStart.subtract(const Duration(days: 60)),
    end: curEnd,
  );
  final allRecent = await txRepo.queryTransactions(
    filter: TransactionFilter(
      startDate: now.subtract(const Duration(days: 180)),
    ),
    limit: 2000,
  );
  return (
    insights: InsightGenerator.generate(
      currentCategories: curCats,
      previousCategories: prevCats,
      weekdayTotals: weekdays,
      indianGrouping: indianGrouping,
    ),
    recurring: RecurringPaymentDetector.detect(allRecent),
  );
});

/// Cached categories, auto-categorization rules, and payee aliases provider.
final categoriesRulesAliasesProvider = FutureProvider<
    ({
      List<CategoryEntity> categories,
      List<CategoryRuleEntity> rules,
      List<PayeeAliasEntity> aliases,
    })>((ref) async {
  ref.watch(dataMutationProvider);
  final catRepo = ref.watch(categoryBudgetRepositoryProvider);
  final cats = await catRepo.listCategories();
  final rules = await catRepo.listRules();
  final aliases = await catRepo.listAliases();
  return (categories: cats, rules: rules, aliases: aliases);
});

/// Combined Budgets, Auto-Insights, Recurring Payments, Categories, Rules &
/// Payee Aliases screen.
class BudgetsInsightsScreen extends ConsumerStatefulWidget {
  /// Creates a [BudgetsInsightsScreen].
  const BudgetsInsightsScreen({super.key});

  @override
  ConsumerState<BudgetsInsightsScreen> createState() =>
      _BudgetsInsightsScreenState();
}

class _BudgetsInsightsScreenState extends ConsumerState<BudgetsInsightsScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    ref.watch(dataMutationProvider);

    final arg = switch (_tabIndex) {
      0 => '--caps',
      1 => '--insights',
      _ => '--rules',
    };

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'budgets',
        commandArgs: theme.showPromptChrome ? arg : null,
        actions: <Widget>[
          IconButton(
            tooltip: 'Add Budget or Category',
            icon: Icon(
              Icons.add_box_rounded,
              color: theme.foregroundColor,
            ),
            onPressed: () {
              if (_tabIndex == 0) {
                _showAddBudgetSheet(context);
              } else {
                _showAddCategoryOrRuleSheet(context);
              }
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
              AppTokens.space4,
            ),
            child: TerminalSegmentedControl<int>(
              segments: const <int, String>{
                0: 'Budgets',
                1: 'Insights',
                2: 'Categories',
              },
              selectedValue: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Expanded(
            child: TerminalTabTransition(
              child: KeyedSubtree(
                key: ValueKey<int>(_tabIndex),
                child: switch (_tabIndex) {
                  0 => _buildBudgetsTab(context, theme),
                  1 => _buildInsightsTab(context, theme),
                  _ => _buildCategoriesRulesTab(context, theme),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetsTab(BuildContext context, TerminalThemeData theme) {
    final appearance = ref.watch(appearanceControllerProvider);
    final catRepo = ref.watch(categoryBudgetRepositoryProvider);
    final budgetsAsync = ref.watch(budgetsListProvider);

    return budgetsAsync.when(
      skipLoadingOnReload: true,
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (err, _) => Center(
        child: Text(
          'Could not load budgets: $err',
          style: TextStyle(color: theme.foregroundColor),
        ),
      ),
      data: (budgets) {
        final alerts = budgets
            .where((b) => b.isExceeded100 || b.isWarning80)
            .toList(growable: false);

        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: <Widget>[
            for (final alert in alerts) ...<Widget>[
              TerminalCard(
                backgroundColor: (alert.isExceeded100
                        ? theme.negativeColor
                        : theme.warningColor)
                    .withValues(alpha: 0.12),
                borderColor: alert.isExceeded100
                    ? theme.negativeColor.withValues(alpha: 0.65)
                    : theme.warningColor.withValues(alpha: 0.65),
                child: Row(
                  children: <Widget>[
                    Icon(
                      alert.isExceeded100
                          ? Icons.error_outline_rounded
                          : Icons.warning_amber_rounded,
                      color: alert.isExceeded100
                          ? theme.negativeColor
                          : theme.warningColor,
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Text(
                        alert.isExceeded100
                            ? '${alert.categoryName ?? 'Monthly'} budget exceeded (${(alert.progress * 100).round()}%)!'
                            : '${alert.categoryName ?? 'Monthly'} budget reached ${(alert.progress * 100).round()}% warning.',
                        style: theme.monoStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: theme.foregroundColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space12),
            ],
            if (budgets.isEmpty)
              TerminalCard(
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 36,
                      color: theme.mutedForegroundColor,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      'No monthly budgets set yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: theme.foregroundColor,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      'Set an overall monthly cap or per-category budgets with '
                      '80% warning and 100% threshold alerts.',
                      textAlign: TextAlign.center,
                      style: theme.monoStyle(
                        fontSize: 12,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space16),
                    TerminalButton(
                      label: 'Create Monthly Budget',
                      icon: Icons.add_rounded,
                      onPressed: () => _showAddBudgetSheet(context),
                    ),
                  ],
                ),
              )
            else
              ...budgets.map((b) {
                final remaining = b.limitPaise - b.spentPaise;
                final statusColor = b.isExceeded100
                    ? theme.negativeColor
                    : (b.isWarning80
                        ? theme.warningColor
                        : theme.positiveColor);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space12),
                  child: TerminalCard(
                    onTap: () => _showAddBudgetSheet(
                      context,
                      initialCategoryId: b.categoryId,
                      initialLimitRupees: (b.limitPaise / 100).round(),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TerminalToolHeader(
                                toolName: 'Cap',
                                argument: b.categoryId == null
                                    ? 'Monthly Overall'
                                    : (b.categoryName ?? 'Category'),
                                dotColor: statusColor,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete budget',
                              iconSize: 18,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.mutedForegroundColor,
                              ),
                              onPressed: () async {
                                final ok = await TerminalDialog.confirm(
                                  context,
                                  title: 'Remove Budget?',
                                  message:
                                      'Delete ${b.categoryName ?? 'Monthly Overall'} budget?',
                                  confirmLabel: 'Remove',
                                  destructive: true,
                                );
                                if (ok) await catRepo.deleteBudget(b.id);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.space8),
                        TerminalProgressBar(progress: b.progress),
                        const SizedBox(height: AppTokens.space8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              '${CurrencyFormatter.formatPaise(b.spentPaise, useIndianGrouping: appearance.indianGrouping, masked: appearance.hideAmountsByDefault)} / '
                              '${CurrencyFormatter.formatPaise(b.limitPaise, useIndianGrouping: appearance.indianGrouping, masked: appearance.hideAmountsByDefault)}',
                              style: theme.monoStyle(
                                fontSize: 12,
                                color: theme.mutedForegroundColor,
                              ),
                            ),
                            Text(
                              remaining >= 0
                                  ? '${CurrencyFormatter.formatPaise(remaining, useIndianGrouping: appearance.indianGrouping, masked: appearance.hideAmountsByDefault)} left'
                                  : '${CurrencyFormatter.formatPaise(remaining.abs(), useIndianGrouping: appearance.indianGrouping, masked: appearance.hideAmountsByDefault)} over',
                              style: theme.monoStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: remaining >= 0
                                    ? theme.positiveColor
                                    : theme.negativeColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildInsightsTab(BuildContext context, TerminalThemeData theme) {
    final appearance = ref.watch(appearanceControllerProvider);
    final insightsAsync = ref.watch(insightsAndRecurringProvider);

    return insightsAsync.when(
      skipLoadingOnReload: true,
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (err, _) => Center(
        child: Text(
          'Could not load insights: $err',
          style: TextStyle(color: theme.foregroundColor),
        ),
      ),
      data: (data) {
        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: <Widget>[
            Text(
              'Auto-Insights',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            if (data.insights.isEmpty)
              TerminalCard(
                child: Text(
                  'More insights will appear once you have transactions across multiple days or months.',
                  style: theme.monoStyle(
                    fontSize: 12,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              )
            else
              ...data.insights.map((i) {
                final color = i.isWarning
                    ? theme.warningColor
                    : (i.isPositive ? theme.positiveColor : theme.accentColor);
                final icon = i.isWarning
                    ? Icons.warning_amber_rounded
                    : (i.isPositive
                        ? Icons.trending_down_rounded
                        : Icons.insights_rounded);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: TerminalCard(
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
                          color: color.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(theme.controlRadius),
                          border: Border.all(
                            color: color.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Icon(icon, color: color, size: 18),
                      ),
                      title: Text(i.title),
                      subtitle: Text(i.subtitle),
                    ),
                  ),
                );
              }),
            const SizedBox(height: AppTokens.space20),
            Text(
              'Detected Recurring Payments',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            if (data.recurring.isEmpty)
              TerminalCard(
                child: Text(
                  'No recurring UPI subscriptions or bills detected yet.',
                  style: theme.monoStyle(
                    fontSize: 12,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              )
            else
              ...data.recurring.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: TerminalCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    child: TerminalListTile(
                      leading: CategoryBadge(
                        categoryName: r.payeeName,
                        colorValue: theme.accentColor.toARGB32(),
                      ),
                      title: Text(r.payeeName),
                      subtitle: Text(
                        'Every ~${r.intervalDays}d (${r.occurrences}x) · Next: ${DateFormatter.shortDate(r.nextExpectedAt)}',
                      ),
                      trailing: Text(
                        CurrencyFormatter.formatPaise(
                          r.averageAmountPaise,
                          useIndianGrouping: appearance.indianGrouping,
                          masked: appearance.hideAmountsByDefault,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCategoriesRulesTab(
    BuildContext context,
    TerminalThemeData theme,
  ) {
    final catRepo = ref.watch(categoryBudgetRepositoryProvider);
    final dataAsync = ref.watch(categoriesRulesAliasesProvider);
    return dataAsync.when(
      skipLoadingOnReload: true,
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.accentColor),
      ),
      error: (err, _) => Center(
        child: Text(
          'Could not load categories: $err',
          style: TextStyle(color: theme.foregroundColor),
        ),
      ),
      data: (data) {
        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space8,
            AppTokens.space16,
            AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Categories (${data.categories.length})',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: theme.foregroundColor,
                  ),
                ),
                TerminalButton(
                  label: '+ Category',
                  variant: TerminalButtonVariant.secondary,
                  onPressed: () => _showAddCategoryOrRuleSheet(context),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: data.categories.map((c) {
                return TerminalChip(
                  label: c.name,
                  icon: CategoryBadge.iconForCategory(c.name),
                  color: Color(c.color),
                  selected: !c.isDefault,
                  onDelete: c.isDefault
                      ? null
                      : () => catRepo.deleteCustomCategory(c.id),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: AppTokens.space20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Auto-Categorization Rules',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: theme.foregroundColor,
                  ),
                ),
                TerminalButton(
                  label: '+ Rule',
                  variant: TerminalButtonVariant.secondary,
                  onPressed: () =>
                      _showAddRuleSheet(context, data.categories),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            if (data.rules.isEmpty)
              TerminalCard(
                child: Text(
                  'No custom rules yet. Create a rule here or from any Transaction Detail screen.',
                  style: theme.monoStyle(
                    fontSize: 12,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              )
            else
              ...data.rules.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: TerminalCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    child: TerminalListTile(
                      dense: true,
                      title: Text('"${r.keywordOrVpa}" → ${r.categoryName}'),
                      subtitle: Text('Priority ${r.priority}'),
                      trailing: IconButton(
                        tooltip: 'Delete rule',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: theme.negativeColor,
                        ),
                        onPressed: () => catRepo.deleteRule(r.id),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.space20),
            Text(
              'Payee Aliases',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            if (data.aliases.isEmpty)
              TerminalCard(
                child: Text(
                  'Rename raw UPI handles like "PAYTM-8123@ybl" to "Chai Wala" on any transaction.',
                  style: theme.monoStyle(
                    fontSize: 12,
                    color: theme.mutedForegroundColor,
                  ),
                ),
              )
            else
              ...data.aliases.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: TerminalCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    child: TerminalListTile(
                      dense: true,
                      title: Text(a.displayName),
                      subtitle: Text('Raw: ${a.rawName}'),
                      trailing: IconButton(
                        tooltip: 'Delete alias',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: theme.negativeColor,
                        ),
                        onPressed: () => catRepo.deleteAlias(a.rawName),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _showAddBudgetSheet(
    BuildContext context, {
    int? initialCategoryId,
    int initialLimitRupees = 15000,
  }) async {
    final catRepo = ref.read(categoryBudgetRepositoryProvider);
    final categories = await catRepo.listCategories();
    if (!context.mounted) return;

    var selectedCategoryId = initialCategoryId;
    final limitCtrl = TextEditingController(text: '$initialLimitRupees');

    try {
      await showTerminalBottomSheet<void>(
        context: context,
        title: 'Set Monthly Budget',
        builder: (sheetCtx) => StatefulBuilder(
          builder: (_, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TerminalTextField(
                  controller: limitCtrl,
                  labelText: 'Monthly Limit (₹)',
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.currency_rupee_rounded,
                ),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: <Widget>[
                    TerminalChip(
                      label: 'Overall Monthly',
                      selected: selectedCategoryId == null,
                      onTap: () =>
                          setModalState(() => selectedCategoryId = null),
                    ),
                    ...categories.map(
                      (c) => TerminalChip(
                        label: c.name,
                        icon: CategoryBadge.iconForCategory(c.name),
                        color: Color(c.color),
                        selected: selectedCategoryId == c.id,
                        onTap: () =>
                            setModalState(() => selectedCategoryId = c.id),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                TerminalButton(
                  label: 'Save Budget',
                  isExpanded: true,
                  onPressed: () async {
                    final rupees = int.tryParse(limitCtrl.text.trim()) ?? 0;
                    if (rupees <= 0) return;
                    await catRepo.upsertBudget(
                      categoryId: selectedCategoryId,
                      limitPaise: rupees * 100,
                    );
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      limitCtrl.dispose();
    }
  }

  Future<void> _showAddCategoryOrRuleSheet(BuildContext context) async {
    final catRepo = ref.read(categoryBudgetRepositoryProvider);
    final nameCtrl = TextEditingController();
    var selectedTag = 'TAG';
    var selectedColor = AppTokens.accentPresets.first;
    const tags = <String>['TAG', 'CAFE', 'GAME', 'BOOK', 'PETS', 'GIFT', 'GYM', 'HOME'];

    try {
      await showTerminalBottomSheet<void>(
        context: context,
        title: 'New Custom Category',
        builder: (sheetCtx) => StatefulBuilder(
          builder: (_, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TerminalTextField(
                controller: nameCtrl,
                labelText: 'Category Name',
                hintText: 'e.g. Coffee, Pets, Rent',
              ),
              const SizedBox(height: AppTokens.space12),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: tags.map((t) {
                  return TerminalChip(
                    label: t,
                    selected: selectedTag == t,
                    onTap: () => setModalState(() => selectedTag = t),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: AppTokens.space12),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: AppTokens.accentPresets.map((c) {
                  final active = selectedColor.toARGB32() == c.toARGB32();
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedColor = c),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white,
                          width: active ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: AppTokens.space16),
              TerminalButton(
                label: 'Create Category',
                isExpanded: true,
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  await catRepo.saveCategory(
                    name: name,
                    icon: selectedTag,
                    color: selectedColor.toARGB32(),
                  );
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      nameCtrl.dispose();
    }
  }

  Future<void> _showAddRuleSheet(
    BuildContext context,
    List<CategoryEntity> categories,
  ) async {
    if (categories.isEmpty) return;
    final keywordCtrl = TextEditingController();
    var catId = categories.first.id;
    final txRepo = ref.read(transactionRepositoryProvider);

    try {
      await showTerminalBottomSheet<void>(
        context: context,
        title: 'Add Auto-Category Rule',
        builder: (sheetCtx) => StatefulBuilder(
          builder: (_, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TerminalTextField(
                  controller: keywordCtrl,
                  labelText: 'Keyword or VPA',
                  hintText: 'e.g. blue tokai or rent@ybl',
                ),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: categories.map((c) {
                    return TerminalChip(
                      label: c.name,
                      icon: CategoryBadge.iconForCategory(c.name),
                      color: Color(c.color),
                      selected: catId == c.id,
                      onTap: () => setModalState(() => catId = c.id),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: AppTokens.space16),
                TerminalButton(
                  label: 'Save & Apply to Existing',
                  isExpanded: true,
                  onPressed: () async {
                    final kw = keywordCtrl.text.trim();
                    if (kw.isEmpty) return;
                    await txRepo.applyCategoryToAllFromPayee(
                      keywordOrVpa: kw,
                      categoryId: catId,
                    );
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      keywordCtrl.dispose();
    }
  }
}
