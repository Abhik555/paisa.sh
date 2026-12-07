/// Transaction direction detected from an SMS.
enum ParsedTransactionType {
  /// Outgoing UPI expense / payment.
  debit,

  /// Incoming UPI receipt / refund (only stored when credit tracking is on).
  credit,
}

/// Reason an SMS was rejected by the UPI parser.
enum ParseRejectionReason {
  /// Sender ID did not match any known bank or wallet code.
  notBankSender,

  /// Message is an OTP or verification code.
  excludedOtp,

  /// Message is a promotional or marketing alert.
  excludedPromo,

  /// Message reports a failed, declined, or reversed payment.
  excludedFailedOrReversed,

  /// Message is a balance inquiry or statement alert without a transfer.
  excludedBalanceOnly,

  /// Message is a card or ATM cash transaction without UPI.
  excludedCardOrAtm,

  /// Message is a pre-debit mandate or autopay reminder, not a settled payment.
  excludedMandateReminder,

  /// Message is a credit/receipt and user disabled credit tracking.
  excludedCreditDisabled,

  /// No valid INR/Rs/₹ amount could be extracted.
  noAmountFound,

  /// Extraction confidence fell below the parser acceptance threshold.
  lowConfidence,
}

/// Structured transaction extracted from a single Indian bank/wallet UPI SMS.
class ParsedUpiTransaction {
  /// Creates a [ParsedUpiTransaction].
  const ParsedUpiTransaction({
    required this.amountPaise,
    required this.type,
    required this.payeeName,
    required this.transactionDate,
    required this.categoryName,
    required this.confidence,
    required this.strategyId,
    required this.dedupeHash,
    required this.smsSender,
    required this.rawBody,
    required this.smsTimestampMs,
    this.payeeVpa,
    this.bank,
    this.accountLast4,
    this.upiRef,
  });

  /// Transaction amount stored as exact integer paise (e.g. `₹500.00` = `50000`).
  final int amountPaise;

  /// Debit or credit transaction type.
  final ParsedTransactionType type;

  /// Cleaned title-case payee / merchant name.
  final String payeeName;

  /// Extracted UPI VPA (e.g. `swiggy@okaxis`) if present.
  final String? payeeVpa;

  /// Canonical bank or wallet name.
  final String? bank;

  /// Last 4 digits of the debited/credited account.
  final String? accountLast4;

  /// 12-digit UPI Reference / RRN if found.
  final String? upiRef;

  /// Resolved transaction date/time.
  final DateTime transactionDate;

  /// Auto-assigned category name.
  final String categoryName;

  /// Strategy confidence score in `0.0..1.0`.
  final double confidence;

  /// Identifier of the winning parser strategy.
  final String strategyId;

  /// Deterministic SHA-256 fallback dedupe hash of `(sender + body + timestamp)`.
  final String dedupeHash;

  /// Original SMS sender header.
  final String smsSender;

  /// Original SMS body text.
  final String rawBody;

  /// Original SMS timestamp in epoch milliseconds.
  final int smsTimestampMs;
}

/// Result returned by parsing an SMS message.
sealed class SmsParseOutcome {
  /// Creates an [SmsParseOutcome].
  const SmsParseOutcome();
}

/// Successful UPI transaction extraction.
final class ParsedTransactionOutcome extends SmsParseOutcome {
  /// Creates a [ParsedTransactionOutcome].
  const ParsedTransactionOutcome(this.transaction);

  /// Extracted transaction payload.
  final ParsedUpiTransaction transaction;
}

/// Rejected or non-UPI SMS outcome with diagnostic reason.
final class RejectedSmsOutcome extends SmsParseOutcome {
  /// Creates a [RejectedSmsOutcome].
  const RejectedSmsOutcome({
    required this.reason,
    this.strategyId = 'none',
    this.detail,
  });

  /// Why the SMS was filtered out.
  final ParseRejectionReason reason;

  /// Strategy or stage that rejected the SMS.
  final String strategyId;

  /// Optional human-readable diagnostic detail for the Debug TestBench.
  final String? detail;
}

/// User or built-in keyword/VPA category rule evaluated during parsing.
class ParsingCategoryRule {
  /// Creates a [ParsingCategoryRule].
  const ParsingCategoryRule({
    required this.keywordOrVpa,
    required this.categoryName,
    this.priority = 0,
  });

  /// Lowercase keyword or VPA fragment to match.
  final String keywordOrVpa;

  /// Target category name.
  final String categoryName;

  /// Higher priority rules win on ties.
  final int priority;
}
