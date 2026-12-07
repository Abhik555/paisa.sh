import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';

/// Modal Terminal filter, sort, and preset editor bottom sheet.
class TransactionFilterSheet extends StatefulWidget {
  /// Creates a [TransactionFilterSheet].
  const TransactionFilterSheet({
    required this.initialFilter,
    required this.categories,
    required this.banks,
    required this.accounts,
    required this.presets,
    required this.onApply,
    required this.onSavePreset,
    required this.onDeletePreset,
    super.key,
  });

  /// Current active filter.
  final TransactionFilter initialFilter;

  /// Available categories.
  final List<CategoryEntity> categories;

  /// Distinct banks.
  final List<String> banks;

  /// Distinct account last-4 suffixes.
  final List<String> accounts;

  /// Saved presets.
  final List<FilterPresetEntity> presets;

  /// Apply callback.
  final ValueChanged<TransactionFilter> onApply;

  /// Save preset callback `(name, filter)`.
  final Future<void> Function(String name, TransactionFilter filter) onSavePreset;

  /// Delete preset callback.
  final Future<void> Function(int presetId) onDeletePreset;

  @override
  State<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<TransactionFilterSheet> {
  late TransactionFilter _filter = widget.initialFilter;
  late final TextEditingController _minCtrl = TextEditingController(
    text: _filter.minAmountPaise != null
        ? (_filter.minAmountPaise! / 100).round().toString()
        : '',
  );
  late final TextEditingController _maxCtrl = TextEditingController(
    text: _filter.maxAmountPaise != null
        ? (_filter.maxAmountPaise! / 100).round().toString()
        : '',
  );
  late final TextEditingController _tagCtrl = TextEditingController(
    text: _filter.tag ?? '',
  );
  final TextEditingController _presetNameCtrl = TextEditingController();

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _tagCtrl.dispose();
    _presetNameCtrl.dispose();
    super.dispose();
  }

  TransactionFilter _collectFilter() {
    final minRupees = int.tryParse(_minCtrl.text.trim());
    final maxRupees = int.tryParse(_maxCtrl.text.trim());
    final tag = _tagCtrl.text.trim();
    return _filter.copyWith(
      minAmountPaise: minRupees != null ? minRupees * 100 : null,
      clearMinAmount: minRupees == null,
      maxAmountPaise: maxRupees != null ? maxRupees * 100 : null,
      clearMaxAmount: maxRupees == null,
      tag: tag.isNotEmpty ? tag : null,
      clearTag: tag.isEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (widget.presets.isNotEmpty) ...<Widget>[
            Text(
              'Saved Presets',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: widget.presets.map((p) {
                return TerminalChip(
                  label: p.name,
                  icon: Icons.bookmark_outline_rounded,
                  onTap: () {
                    final parsed = TransactionFilter.fromJson(
                      jsonDecode(p.filterJson) as Map<String, Object?>,
                    );
                    widget.onApply(parsed);
                    Navigator.of(context).pop();
                  },
                  onDelete: () => widget.onDeletePreset(p.id),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: AppTokens.space16),
          ],

          Text(
            'Sort By',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: <(TransactionSort, String)>[
              (TransactionSort.dateDesc, 'Newest'),
              (TransactionSort.dateAsc, 'Oldest'),
              (TransactionSort.amountDesc, 'Amount High'),
              (TransactionSort.amountAsc, 'Amount Low'),
              (TransactionSort.merchantAsc, 'Merchant A–Z'),
              (TransactionSort.categoryAsc, 'Category'),
              (TransactionSort.frequencyDesc, 'Frequency'),
            ].map((item) {
              return TerminalChip(
                label: item.$2,
                selected: _filter.sort == item.$1,
                onTap: () =>
                    setState(() => _filter = _filter.copyWith(sort: item.$1)),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppTokens.space16),

          Text(
            'Date Range',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: <Widget>[
              TerminalChip(
                label: 'Anytime',
                selected: _filter.startDate == null && _filter.endDate == null,
                onTap: () => setState(
                  () => _filter = _filter.copyWith(
                    clearStartDate: true,
                    clearEndDate: true,
                  ),
                ),
              ),
              TerminalChip(
                label: 'Last 7d',
                onTap: () {
                  final now = DateTime.now();
                  setState(
                    () => _filter = _filter.copyWith(
                      startDate: now.subtract(const Duration(days: 7)),
                      endDate: now,
                    ),
                  );
                },
              ),
              TerminalChip(
                label: 'This Month',
                onTap: () {
                  final now = DateTime.now();
                  setState(
                    () => _filter = _filter.copyWith(
                      startDate: DateTime(now.year, now.month),
                      endDate: now,
                    ),
                  );
                },
              ),
              TerminalChip(
                label: _filter.startDate != null
                    ? '${DateFormatter.shortDate(_filter.startDate!)}–${DateFormatter.shortDate(_filter.endDate ?? DateTime.now())}'
                    : 'Pick Range',
                icon: Icons.date_range_outlined,
                selected: _filter.startDate != null,
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2018),
                    lastDate: now,
                  );
                  if (picked != null && mounted) {
                    setState(
                      () => _filter = _filter.copyWith(
                        startDate: picked.start,
                        endDate: DateTime(
                          picked.end.year,
                          picked.end.month,
                          picked.end.day,
                          23,
                          59,
                          59,
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          Text(
            'Amount Range (₹)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: <Widget>[
              Expanded(
                child: TerminalTextField(
                  controller: _minCtrl,
                  hintText: 'Min ₹',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: TerminalTextField(
                  controller: _maxCtrl,
                  hintText: 'Max ₹',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          Text(
            'Transaction Type',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalSegmentedControl<int>(
            segments: const <int, String>{0: 'All', 1: 'Debits', 2: 'Credits'},
            selectedValue: switch (_filter.type) {
              null => 0,
              TransactionType.debit => 1,
              TransactionType.credit => 2,
            },
            onChanged: (v) {
              setState(() {
                _filter = switch (v) {
                  1 => _filter.copyWith(type: TransactionType.debit),
                  2 => _filter.copyWith(type: TransactionType.credit),
                  _ => _filter.copyWith(clearType: true),
                };
              });
            },
          ),
          const SizedBox(height: AppTokens.space16),

          if (widget.categories.isNotEmpty) ...<Widget>[
            Text(
              'Categories',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: widget.categories.map((cat) {
                final active = _filter.categoryIds.contains(cat.id);
                return TerminalChip(
                  label: cat.name,
                  icon: CategoryBadge.iconForCategory(cat.name),
                  color: Color(cat.color),
                  selected: active,
                  onTap: () {
                    final next = Set<int>.from(_filter.categoryIds);
                    if (active) {
                      next.remove(cat.id);
                    } else {
                      next.add(cat.id);
                    }
                    setState(
                      () => _filter = _filter.copyWith(categoryIds: next),
                    );
                  },
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: AppTokens.space16),
          ],

          if (widget.banks.isNotEmpty) ...<Widget>[
            Text(
              'Banks',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: widget.banks.map((bank) {
                final active = _filter.banks.contains(bank);
                return TerminalChip(
                  label: bank,
                  selected: active,
                  onTap: () {
                    final next = Set<String>.from(_filter.banks);
                    if (active) {
                      next.remove(bank);
                    } else {
                      next.add(bank);
                    }
                    setState(() => _filter = _filter.copyWith(banks: next));
                  },
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: AppTokens.space16),
          ],

          if (widget.accounts.isNotEmpty) ...<Widget>[
            Text(
              'Account Last-4',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: widget.accounts.map((acc) {
                final active = _filter.accountsLast4.contains(acc);
                return TerminalChip(
                  label: '••$acc',
                  selected: active,
                  onTap: () {
                    final next = Set<String>.from(_filter.accountsLast4);
                    if (active) {
                      next.remove(acc);
                    } else {
                      next.add(acc);
                    }
                    setState(
                      () => _filter = _filter.copyWith(accountsLast4: next),
                    );
                  },
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: AppTokens.space16),
          ],

          TerminalTextField(
            controller: _tagCtrl,
            labelText: 'Filter by Tag',
            hintText: 'e.g. reimbursable, trip',
            prefixIcon: Icons.label_outline_rounded,
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalListTile(
            dense: true,
            title: const Text('Include Hidden Transactions'),
            trailing: TerminalSwitch(
              value: _filter.includeHidden,
              onChanged: (v) =>
                  setState(() => _filter = _filter.copyWith(includeHidden: v)),
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          Row(
            children: <Widget>[
              Expanded(
                child: TerminalTextField(
                  controller: _presetNameCtrl,
                  hintText: 'Preset name...',
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              TerminalButton(
                label: 'Save',
                variant: TerminalButtonVariant.secondary,
                onPressed: () async {
                  final name = _presetNameCtrl.text.trim();
                  if (name.isEmpty) return;
                  await widget.onSavePreset(name, _collectFilter());
                  _presetNameCtrl.clear();
                },
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space20),

          Row(
            children: <Widget>[
              Expanded(
                child: TerminalButton(
                  label: 'Reset',
                  variant: TerminalButtonVariant.secondary,
                  onPressed: () {
                    widget.onApply(const TransactionFilter());
                    Navigator.of(context).pop();
                  },
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: TerminalButton(
                  label: 'Apply Filters',
                  onPressed: () {
                    widget.onApply(_collectFilter());
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
