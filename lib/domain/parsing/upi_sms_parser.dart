import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'bank_strategies.dart';
import 'exclusion_guard.dart';
import 'extractors.dart';
import 'parsed_sms_result.dart';
import 'sender_filter.dart';

/// Pure Dart UPI SMS parsing engine.
///
/// Zero Flutter or Android imports — runs safely inside background isolates
/// and pure Dart unit tests.
class UpiSmsParser {
  /// Creates a [UpiSmsParser] with optional custom sender codes, category
  /// rules, and credit-tracking preference.
  UpiSmsParser({
    SenderFilter? senderFilter,
    List<BankParsingStrategy>? strategies,
    this.customRules = const <ParsingCategoryRule>[],
    this.includeCredits = false,
    this.minimumConfidence = 0.60,
  }) : senderFilter = senderFilter ?? const SenderFilter(),
       strategies = strategies ?? defaultStrategies;

  /// Default ordered bank/wallet strategies + generic fallback.
  static const List<BankParsingStrategy> defaultStrategies =
      <BankParsingStrategy>[
    HdfcUpiStrategy(),
    SbiUpiStrategy(),
    IciciUpiStrategy(),
    AxisUpiStrategy(),
    KotakUpiStrategy(),
    PnbBobCanaraUpiStrategy(),
    IdfcYesIndusStrategy(),
    PaytmBankUpiStrategy(),
    GenericUpiFallbackStrategy(),
  ];

  /// Sender header matcher.
  final SenderFilter senderFilter;

  /// Active parsing strategies.
  final List<BankParsingStrategy> strategies;

  /// User-defined category keyword/VPA rules.
  final List<ParsingCategoryRule> customRules;

  /// Whether incoming UPI credits (`credited`, `received`) are included.
  final bool includeCredits;

  /// Minimum confidence score required to accept a candidate.
  final double minimumConfidence;

  /// Parses an SMS message with sender/exclusion gating and highest-confidence
  /// strategy selection.
  SmsParseOutcome parse({
    required String sender,
    required String body,
    required int smsTimestampMs,
    bool bypassSenderFilter = false,
  }) {
    final senderMatch = senderFilter.match(sender);
    if (!bypassSenderFilter && !senderMatch.isKnownBank) {
      return RejectedSmsOutcome(
        reason: ParseRejectionReason.notBankSender,
        detail: 'Unrecognized sender: $sender',
      );
    }

    final guard = ExclusionGuard.evaluate(
      body,
      includeCredits: includeCredits,
    );
    if (guard.rejection != null || guard.type == null) {
      return RejectedSmsOutcome(
        reason: guard.rejection ?? ParseRejectionReason.lowConfidence,
        strategyId: 'exclusion_guard',
        detail: 'Filtered by exclusion rules',
      );
    }

    final candidates = <StrategyCandidate>[];
    for (final strategy in strategies) {
      final candidate = strategy.tryParse(
        body: body,
        senderMatch: senderMatch,
        type: guard.type!,
        smsTimestampMs: smsTimestampMs,
      );
      if (candidate != null) {
        candidates.add(candidate);
      }
    }

    if (candidates.isEmpty) {
      final amount = ParsingExtractors.extractAmountPaise(body);
      return RejectedSmsOutcome(
        reason: amount == null
            ? ParseRejectionReason.noAmountFound
            : ParseRejectionReason.lowConfidence,
        detail: 'No strategy matched',
      );
    }

    candidates.sort((a, b) => b.confidence.compareTo(a.confidence));
    final winner = candidates.first;

    if (winner.confidence < minimumConfidence) {
      return RejectedSmsOutcome(
        reason: ParseRejectionReason.lowConfidence,
        strategyId: winner.strategyId,
        detail: 'Confidence ${winner.confidence} < $minimumConfidence',
      );
    }

    final category = ParsingExtractors.assignCategory(
      payeeName: winner.payeeName,
      payeeVpa: winner.payeeVpa,
      rawBody: body,
      customRules: customRules,
    );

    final dedupeHash = computeDedupeHash(
      sender: sender,
      body: body,
      smsTimestampMs: smsTimestampMs,
    );

    return ParsedTransactionOutcome(
      ParsedUpiTransaction(
        amountPaise: winner.amountPaise,
        type: guard.type!,
        payeeName: winner.payeeName,
        payeeVpa: winner.payeeVpa,
        bank: winner.bank ?? senderMatch.bankName,
        accountLast4: winner.accountLast4,
        upiRef: winner.upiRef,
        transactionDate: winner.transactionDate,
        categoryName: category,
        confidence: winner.confidence,
        strategyId: winner.strategyId,
        dedupeHash: dedupeHash,
        smsSender: sender,
        rawBody: body,
        smsTimestampMs: smsTimestampMs,
      ),
    );
  }

  /// Manual override for missed SMS ("Mark as Transaction" action in UI/Debug).
  ///
  /// Bypasses sender filtering and extracts fields best-effort.
  ParsedUpiTransaction? forceParseManual({
    required String sender,
    required String body,
    required int smsTimestampMs,
    ParsedTransactionType forcedType = ParsedTransactionType.debit,
  }) {
    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final senderMatch = senderFilter.match(sender);
    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final candidateOutcome = parse(
      sender: sender,
      body: body,
      smsTimestampMs: smsTimestampMs,
      bypassSenderFilter: true,
    );
    if (candidateOutcome is ParsedTransactionOutcome) {
      return candidateOutcome.transaction;
    }

    final payee = ParsingExtractors.cleanPayeeName(null, vpa: vpa);
    return ParsedUpiTransaction(
      amountPaise: amount,
      type: forcedType,
      payeeName: payee,
      payeeVpa: vpa,
      bank: senderMatch.bankName ?? 'Manual Entry',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
      categoryName: ParsingExtractors.assignCategory(
        payeeName: payee,
        payeeVpa: vpa,
        rawBody: body,
        customRules: customRules,
      ),
      confidence: 0.50,
      strategyId: 'manual_override',
      dedupeHash: computeDedupeHash(
        sender: sender,
        body: body,
        smsTimestampMs: smsTimestampMs,
      ),
      smsSender: sender,
      rawBody: body,
      smsTimestampMs: smsTimestampMs,
    );
  }

  /// Computes a deterministic SHA-256 dedupe key from sender, normalized body,
  /// and SMS timestamp.
  static String computeDedupeHash({
    required String sender,
    required String body,
    required int smsTimestampMs,
  }) {
    final normalizedBody = body.trim().replaceAll(RegExp(r'\s+'), ' ');
    final payload = '${sender.trim().toUpperCase()}|$normalizedBody|$smsTimestampMs';
    return sha256.convert(utf8.encode(payload)).toString();
  }
}
