import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/providers/app_providers.dart';

/// Transaction Detail & Edit screen with Hero transition, category picker,
/// payee alias editor, note/tags editor, "Apply to all from this payee" rule
/// creator, Claude-style SMS parse trace tree, hide/unhide, and delete actions.
class TransactionDetailScreen extends ConsumerStatefulWidget {
  /// Creates a [TransactionDetailScreen].
  const TransactionDetailScreen({
    required this.transaction,
    super.key,
  });

  /// Initial transaction payload passed on navigation.
  final TransactionEntity transaction;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  late final TextEditingController _aliasCtrl = TextEditingController(
    text: widget.transaction.displayAlias ?? '',
  );
  late final TextEditingController _noteCtrl = TextEditingController(
    text: widget.transaction.note ?? '',
  );
  final TextEditingController _tagInputCtrl = TextEditingController();

  late int _selectedCategoryId = widget.transaction.categoryId;
  late final List<String> _tags = List<String>.from(widget.transaction.tags);
  late bool _isHidden = widget.transaction.isHidden;
  List<CategoryEntity> _categories = const <CategoryEntity>[];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats =
        await ref.read(categoryBudgetRepositoryProvider).listCategories();
    if (mounted) {
      setState(() => _categories = cats);
    }
  }

  @override
  void dispose() {
    _aliasCtrl.dispose();
    _noteCtrl.dispose();
    _tagInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _saving = true);
    await ref.read(transactionRepositoryProvider).updateTransaction(
          id: widget.transaction.id,
          rawPayeeName: widget.transaction.payeeName,
          categoryId: _selectedCategoryId,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          tags: _tags,
          isHidden: _isHidden,
          displayAlias: _aliasCtrl.text.trim(),
        );
    await AppHaptics.medium();
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }

  Future<void> _applyToAllFromPayee() async {
    final keyword = widget.transaction.payeeVpa ?? widget.transaction.payeeName;
    final count = await ref
        .read(transactionRepositoryProvider)
        .applyCategoryToAllFromPayee(
          keywordOrVpa: keyword,
          categoryId: _selectedCategoryId,
        );
    await AppHaptics.medium();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Created rule for "$keyword" and updated $count transactions.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final ok = await TerminalDialog.confirm(
      context,
      title: 'Delete Transaction?',
      message:
          'This removes the transaction from Paisa.sh. The original SMS in '
          'your Android inbox is never touched.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref
        .read(transactionRepositoryProvider)
        .deleteTransaction(widget.transaction.id);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final appearance = ref.watch(appearanceControllerProvider);
    final tx = widget.transaction;
    final isCredit = tx.type == TransactionType.credit;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: tx.effectivePayeeName,
        commandArgs: DateFormatter.dayHeader(tx.smsTimestamp),
        showBackButton: true,
        actions: <Widget>[
          IconButton(
            tooltip: _isHidden ? 'Unhide' : 'Hide',
            icon: Icon(
              _isHidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: theme.foregroundColor,
            ),
            onPressed: () => setState(() => _isHidden = !_isHidden),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: theme.negativeColor,
            ),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: <Widget>[
          Hero(
            tag: 'tx_hero_${tx.id}',
            child: Material(
              color: Colors.transparent,
              child: TerminalCard(
                highlighted: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TerminalToolHeader(
                      toolName: 'Entry',
                      argument: 'tx_${tx.id} · ${tx.type.name}',
                      dotColor:
                          isCredit ? theme.positiveColor : theme.accentColor,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      CurrencyFormatter.formatPaise(
                        tx.amountPaise,
                        useIndianGrouping: appearance.indianGrouping,
                        showPlusSign: isCredit,
                      ),
                      style: theme.monoStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: isCredit
                            ? theme.positiveColor
                            : theme.foregroundColor,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space12),
                    TerminalTreeOutput(
                      lines: <({String label, String value, Color? valueColor})>[
                        (
                          label: 'account',
                          value:
                              '${tx.bank ?? 'UPI'}${tx.accountLast4 != null ? ' ••${tx.accountLast4}' : ''} · ${DateFormatter.timeOnly(tx.smsTimestamp)}',
                          valueColor: null,
                        ),
                        if (tx.payeeVpa != null)
                          (
                            label: 'vpa',
                            value: tx.payeeVpa!,
                            valueColor: theme.accentColor,
                          ),
                        if (tx.upiRef != null)
                          (
                            label: 'upi_ref',
                            value: tx.upiRef!,
                            valueColor: null,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TerminalTextField(
                  controller: _aliasCtrl,
                  labelText: 'Display Name Alias (Raw: ${tx.payeeName})',
                  hintText: 'e.g. Chai Wala',
                  prefixIcon: Icons.badge_outlined,
                ),
                const SizedBox(height: AppTokens.space12),
                TerminalTextField(
                  controller: _noteCtrl,
                  labelText: 'Note',
                  hintText: 'Add context or bill split details...',
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: AppTokens.space16),

                Text(
                  'Category',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: theme.foregroundColor,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: _categories.map((cat) {
                    return TerminalChip(
                      label: cat.name,
                      icon: CategoryBadge.iconForCategory(cat.name),
                      color: Color(cat.color),
                      selected: _selectedCategoryId == cat.id,
                      onTap: () =>
                          setState(() => _selectedCategoryId = cat.id),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: AppTokens.space12),
                TerminalButton(
                  label: 'Apply to All from This Payee',
                  variant: TerminalButtonVariant.secondary,
                  icon: Icons.auto_fix_high_outlined,
                  isExpanded: true,
                  onPressed: _applyToAllFromPayee,
                ),
                const SizedBox(height: AppTokens.space16),

                Text(
                  'Tags',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: theme.foregroundColor,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                if (_tags.isNotEmpty) ...<Widget>[
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: _tags.map((t) {
                      return TerminalChip(
                        label: '#$t',
                        selected: true,
                        onDelete: () => setState(() => _tags.remove(t)),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: AppTokens.space8),
                ],
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TerminalTextField(
                        controller: _tagInputCtrl,
                        hintText: 'Add tag...',
                        onSubmitted: (_) => _addTag(),
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    TerminalButton(
                      label: 'Add',
                      variant: TerminalButtonVariant.secondary,
                      onPressed: _addTag,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TerminalToolHeader(
                  toolName: 'RawSms',
                  argument: tx.smsSender,
                ),
                const SizedBox(height: AppTokens.space8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: theme.surfaceAltColor,
                    borderRadius: BorderRadius.circular(theme.controlRadius),
                    border: Border.all(color: theme.borderColor),
                  ),
                  child: SelectableText(
                    tx.rawBody,
                    style: theme.monoStyle(
                      fontSize: 12,
                      color: theme.mutedForegroundColor,
                      height: 1.45,
                    ),
                  ),
                ),
                if (tx.simSlot != null) ...<Widget>[
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    'SIM Slot: ${tx.simSlot}',
                    style: theme.monoStyle(
                      fontSize: 11,
                      color: theme.mutedForegroundColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space20),

          TerminalButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            isExpanded: true,
            isLoading: _saving,
            onPressed: _saving ? null : _saveChanges,
          ),
          const SizedBox(height: AppTokens.space24),
        ],
      ),
    );
  }

  void _addTag() {
    final tag = _tagInputCtrl.text.trim().replaceAll('#', '');
    if (tag.isEmpty || _tags.contains(tag)) return;
    setState(() {
      _tags.add(tag);
      _tagInputCtrl.clear();
    });
  }
}
