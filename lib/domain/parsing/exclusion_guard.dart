import 'parsed_sms_result.dart';

/// Evaluates whether an SMS should be excluded (OTPs, promos, failures,
/// balance-only alerts, card/ATM spends, mandate reminders, or credits).
class ExclusionGuard {
  const ExclusionGuard._();

  static final RegExp _otpRegex = RegExp(
    r'\b(otp|one[\s-]?time[\s-]?password|verification\s*code|secret\s*code|mpin|pin\s+is|do\s+not\s+share)\b',
    caseSensitive: false,
  );

  static final RegExp _promoRegex = RegExp(
    r'\b(win\s+up\s*to|congratulations|pre-?approved|loan\s+offer|apply\s+now|cashback\s+offer|voucher|flat\s+\d+%\s+off|exciting\s+offer|avail\s+now|claim\s+now|credit\s+limit\s+increase|zero\s+joining\s+fee)\b',
    caseSensitive: false,
  );

  static final RegExp _failedRegex = RegExp(
    r'\b(failed|declined|unsuccessful|could\s+not\s+be\s+processed|was\s+not\s+completed|insufficient\s+(?:funds|balance)|reversed|reversal|txn\s+reversed|bounced|rejected|cancelled|canceled)\b',
    caseSensitive: false,
  );

  static final RegExp _mandateReminderRegex = RegExp(
    r'\b(will\s+be\s+debited|to\s+be\s+debited|upcoming\s+(?:mandate|autopay|sip)|e-?mandate\s+(?:created|registered|reminder)|autopay\s+(?:reminder|mandate)|scheduled\s+(?:for|on)|due\s+on\s+\d|standing\s+instruction\s+created)\b',
    caseSensitive: false,
  );

  static final RegExp _debitVerbRegex = RegExp(
    r'\b(debited|sent|paid|transferred|trf\s+to|dr\s+from|spent|upi/p2a|upi/p2m|upi/dr)\b',
    caseSensitive: false,
  );

  static final RegExp _creditVerbRegex = RegExp(
    r'\b(credited|received|deposited|refund|cr\s+to|upi/cr|cashback\s+credited)\b',
    caseSensitive: false,
  );

  static final RegExp _balanceOnlyRegex = RegExp(
    r'\b(avail(?:able)?\s*(?:bal(?:ance)?)|clear\s*bal(?:ance)?|a/c\s*bal(?:ance)?|closing\s*balance|total\s*bal)\b',
    caseSensitive: false,
  );

  static final RegExp _cardOrAtmRegex = RegExp(
    r'\b(atm\s+cash|withdrawn\s+at\s+atm|atm\s+wdl|pos\s+txn|debit\s+card\s+(?:xx|\*|\d|ending)|credit\s+card\s+(?:xx|\*|\d|ending)|spent\s+on\s+(?:your\s+)?(?:hdfc|icici|sbi|axis|kotak)?\s*card|card\s+ending\s+\d{4})\b',
    caseSensitive: false,
  );

  static final RegExp _upiCueRegex = RegExp(
    r'\b(upi|vpa|rrn|upi\s*ref|@ok[a-z]+|@ybl|@ibl|@axl|@paytm|@upi|trf\s+to|upi/p2[am])\b',
    caseSensitive: false,
  );

  /// Evaluates [body] and returns either a [ParseRejectionReason] or a
  /// resolved [ParsedTransactionType].
  static ({ParseRejectionReason? rejection, ParsedTransactionType? type})
      evaluate(
    String body, {
    required bool includeCredits,
  }) {
    if (_otpRegex.hasMatch(body)) {
      return (rejection: ParseRejectionReason.excludedOtp, type: null);
    }
    if (_promoRegex.hasMatch(body)) {
      return (rejection: ParseRejectionReason.excludedPromo, type: null);
    }
    if (_failedRegex.hasMatch(body)) {
      return (
        rejection: ParseRejectionReason.excludedFailedOrReversed,
        type: null,
      );
    }
    if (_mandateReminderRegex.hasMatch(body)) {
      return (
        rejection: ParseRejectionReason.excludedMandateReminder,
        type: null,
      );
    }

    final hasUpiCue = _upiCueRegex.hasMatch(body);
    if (_cardOrAtmRegex.hasMatch(body) && !hasUpiCue) {
      return (rejection: ParseRejectionReason.excludedCardOrAtm, type: null);
    }

    final hasDebit = _debitVerbRegex.hasMatch(body);
    final hasCredit = _creditVerbRegex.hasMatch(body);

    // Handle alerts like "credited back" or pure credits.
    if (hasCredit && !hasDebit) {
      if (!includeCredits) {
        return (
          rejection: ParseRejectionReason.excludedCreditDisabled,
          type: null,
        );
      }
      return (rejection: null, type: ParsedTransactionType.credit);
    }

    // Special case: "Avl Bal" inside a debit alert is normal ("Avl Bal Rs 2400"),
    // so only reject as balance-only if neither debit nor credit verb exists.
    if (_balanceOnlyRegex.hasMatch(body) && !hasDebit && !hasCredit) {
      return (rejection: ParseRejectionReason.excludedBalanceOnly, type: null);
    }

    if (hasDebit) {
      return (rejection: null, type: ParsedTransactionType.debit);
    }

    if (hasCredit && includeCredits) {
      return (rejection: null, type: ParsedTransactionType.credit);
    }

    return (rejection: ParseRejectionReason.lowConfidence, type: null);
  }
}
