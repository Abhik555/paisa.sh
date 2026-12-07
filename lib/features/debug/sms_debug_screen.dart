import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/parsing/parsing.dart';
import '../../domain/providers/app_providers.dart';

/// Debug SMS Parser TestBench allowing users or QA to paste any SMS and inspect
/// strategy selection, confidence score, extracted fields, or force-save misses.
class SmsDebugScreen extends ConsumerStatefulWidget {
  /// Creates an [SmsDebugScreen].
  const SmsDebugScreen({super.key});

  @override
  ConsumerState<SmsDebugScreen> createState() => _SmsDebugScreenState();
}

class _SmsDebugScreenState extends ConsumerState<SmsDebugScreen> {
  final TextEditingController _senderCtrl =
      TextEditingController(text: 'VM-HDFCBK');
  final TextEditingController _bodyCtrl = TextEditingController(
    text:
        'Rs.500.00 debited from A/c XX1234 on 12-11-26 to VPA swiggy@okaxis (UPI Ref No 432112345678)',
  );

  SmsParseOutcome? _outcome;
  bool _includeCredits = true;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _runParse();
  }

  @override
  void dispose() {
    _senderCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  void _runParse() {
    final parser = UpiSmsParser(includeCredits: _includeCredits);
    setState(() {
      _statusMessage = null;
      _outcome = parser.parse(
        sender: _senderCtrl.text,
        body: _bodyCtrl.text,
        smsTimestampMs: DateTime.now().millisecondsSinceEpoch,
      );
    });
  }

  Future<void> _forceSaveAsTransaction() async {
    final parser = UpiSmsParser(includeCredits: _includeCredits);
    final tx = parser.forceParseManual(
      sender: _senderCtrl.text,
      body: _bodyCtrl.text,
      smsTimestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (tx == null) {
      setState(() {
        _statusMessage = 'No valid INR amount found to save.';
      });
      return;
    }
    final inserted = await ref
        .read(transactionRepositoryProvider)
        .saveParsedTransactions(
          <ParsedUpiTransaction>[tx],
          isManualOverride: true,
        );
    setState(() {
      _statusMessage = inserted > 0
          ? 'Saved transaction (${CurrencyFormatter.formatPaise(tx.amountPaise)})!'
          : 'Transaction already exists (deduplicated).';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'parser',
        commandArgs: theme.showPromptChrome ? '--testbench' : null,
        showBackButton: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: <Widget>[
          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TerminalTextField(
                  controller: _senderCtrl,
                  labelText: 'Sender ID (e.g. VM-HDFCBK, AX-SBIUPI)',
                  prefixIcon: Icons.alternate_email_rounded,
                  onChanged: (_) => _runParse(),
                ),
                const SizedBox(height: AppTokens.space12),
                TerminalTextField(
                  controller: _bodyCtrl,
                  labelText: 'Raw SMS Body',
                  maxLines: 4,
                  onChanged: (_) => _runParse(),
                ),
                const SizedBox(height: AppTokens.space8),
                TerminalListTile(
                  dense: true,
                  title: const Text('Include Credit / Income SMS'),
                  trailing: TerminalSwitch(
                    value: _includeCredits,
                    onChanged: (v) {
                      _includeCredits = v;
                      _runParse();
                    },
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TerminalButton(
                        label: 'Parse SMS',
                        icon: Icons.bolt_rounded,
                        onPressed: _runParse,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: TerminalButton(
                        label: 'Mark as Txn',
                        variant: TerminalButtonVariant.secondary,
                        icon: Icons.add_task_rounded,
                        onPressed: _forceSaveAsTransaction,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          if (_statusMessage != null) ...<Widget>[
            TerminalCard(
              borderColor: theme.accentColor.withValues(alpha: 0.7),
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Text(
                _statusMessage!,
                style: theme.monoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.accentColor,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
          ],
          if (_outcome case final ParsedTransactionOutcome ok)
            _buildSuccessCard(context, theme, ok.transaction)
          else if (_outcome case final RejectedSmsOutcome rejected)
            _buildRejectedCard(context, theme, rejected),
        ],
      ),
    );
  }

  Widget _buildSuccessCard(
    BuildContext context,
    TerminalThemeData theme,
    ParsedUpiTransaction tx,
  ) {
    return TerminalCard(
      borderColor: theme.positiveColor.withValues(alpha: 0.55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'Match',
            argument: '${tx.strategyId} · ${(tx.confidence * 100).round()}%',
            dotColor: theme.positiveColor,
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalTreeOutput(
            lines: <({String label, String value, Color? valueColor})>[
              (
                label: 'amount',
                value: CurrencyFormatter.formatPaise(tx.amountPaise),
                valueColor: theme.foregroundColor,
              ),
              (
                label: 'type',
                value: tx.type.name.toUpperCase(),
                valueColor: tx.type == ParsedTransactionType.credit
                    ? theme.positiveColor
                    : theme.accentColor,
              ),
              (label: 'payee', value: tx.payeeName, valueColor: null),
              if (tx.payeeVpa != null)
                (label: 'vpa', value: tx.payeeVpa!, valueColor: null),
              (label: 'bank', value: tx.bank ?? 'Unknown', valueColor: null),
              if (tx.accountLast4 != null)
                (
                  label: 'account',
                  value: '••${tx.accountLast4}',
                  valueColor: null,
                ),
              if (tx.upiRef != null)
                (label: 'upi_ref', value: tx.upiRef!, valueColor: null),
              (label: 'category', value: tx.categoryName, valueColor: null),
              (
                label: 'date',
                value: DateFormatter.dayHeader(tx.transactionDate),
                valueColor: null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedCard(
    BuildContext context,
    TerminalThemeData theme,
    RejectedSmsOutcome rejected,
  ) {
    return TerminalCard(
      borderColor: theme.warningColor.withValues(alpha: 0.6),
      backgroundColor: theme.warningColor.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'Rejected',
            argument: rejected.reason.name,
            dotColor: theme.warningColor,
          ),
          if (rejected.detail != null) ...<Widget>[
            const SizedBox(height: AppTokens.space8),
            Text(
              rejected.detail!,
              style: theme.monoStyle(
                fontSize: 12,
                color: theme.mutedForegroundColor,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          Text(
            'Tip: Tap "Mark as Txn" above if this was a legitimate UPI payment.',
            style: theme.monoStyle(
              fontSize: 11,
              color: theme.mutedForegroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
