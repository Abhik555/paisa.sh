import 'extractors.dart';
import 'parsed_sms_result.dart';
import 'sender_filter.dart';

/// Candidate extraction produced by a single [BankParsingStrategy].
class StrategyCandidate {
  /// Creates a [StrategyCandidate].
  const StrategyCandidate({
    required this.strategyId,
    required this.confidence,
    required this.amountPaise,
    required this.payeeName,
    required this.transactionDate,
    this.payeeVpa,
    this.bank,
    this.accountLast4,
    this.upiRef,
  });

  /// Unique strategy identifier.
  final String strategyId;

  /// Confidence score in `0.0..1.0` (highest wins).
  final double confidence;

  /// Extracted amount in integer paise.
  final int amountPaise;

  /// Cleaned payee name.
  final String payeeName;

  /// Optional VPA.
  final String? payeeVpa;

  /// Bank name.
  final String? bank;

  /// Account last 4 digits.
  final String? accountLast4;

  /// 12-digit UPI reference number.
  final String? upiRef;

  /// Transaction timestamp.
  final DateTime transactionDate;
}

/// Strategy contract for extracting UPI transaction details from an SMS.
abstract class BankParsingStrategy {
  /// Creates a [BankParsingStrategy].
  const BankParsingStrategy();

  /// Unique identifier for reporting and diagnostics.
  String get id;

  /// Attempts to parse [body] given [senderMatch], [type], and [smsTimestampMs].
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  });
}

/// Strategy for HDFC Bank (`HDFCBK`, `HDFC`) UPI SMS formats.
class HdfcUpiStrategy extends BankParsingStrategy {
  /// Creates an [HdfcUpiStrategy].
  const HdfcUpiStrategy();

  @override
  String get id => 'hdfc_upi';

  static final RegExp _sentToRegex = RegExp(
    r'(?:to|from)\s+(?:VPA\s+)?([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:on\b|Ref\b|UPI\s*Ref|Not\s+You|\(|$))',
    caseSensitive: false,
  );

  static final RegExp _infoRegex = RegExp(
    r'Info\s*:\s*UPI/[A-Za-z0-9]+/([^/\r\n]+)',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isHdfc =
        senderMatch.normalizedCode.contains('HDFC') ||
        body.toUpperCase().contains('HDFC BANK');
    if (!isHdfc) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    String? rawPayee;
    final infoMatch = _infoRegex.firstMatch(body);
    if (infoMatch != null) {
      rawPayee = infoMatch.group(1);
    } else {
      for (final m in _sentToRegex.allMatches(body)) {
        final candidate = m.group(1)?.trim();
        if (candidate != null &&
            !candidate.toUpperCase().startsWith('HDFC') &&
            !candidate.toUpperCase().startsWith('A/C') &&
            !candidate.toUpperCase().startsWith('XX')) {
          rawPayee = candidate;
          break;
        }
      }
    }

    // Handle multi-line HDFC format where VPA is followed by newline + Name.
    if (rawPayee == null && vpa != null) {
      final lines = body.split(RegExp(r'\r?\n'));
      final vpaLineIndex = lines.indexWhere((l) => l.toLowerCase().contains(vpa));
      if (vpaLineIndex >= 0 && vpaLineIndex + 1 < lines.length) {
        final nextLine = lines[vpaLineIndex + 1].trim();
        if (nextLine.isNotEmpty &&
            !nextLine.toLowerCase().startsWith('on ') &&
            !nextLine.toLowerCase().startsWith('ref')) {
          rawPayee = nextLine;
        }
      }
    }

    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);
    var confidence = 0.82;
    if (upiRef != null) confidence += 0.10;
    if (vpa != null || rawPayee != null) confidence += 0.05;
    if (accountLast4 != null) confidence += 0.02;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'HDFC Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for State Bank of India (`SBIUPI`, `SBIPSG`, `ATMSBI`, `SBI`) UPI SMS.
class SbiUpiStrategy extends BankParsingStrategy {
  /// Creates an [SbiUpiStrategy].
  const SbiUpiStrategy();

  @override
  String get id => 'sbi_upi';

  static final RegExp _trfToRegex = RegExp(
    r'(?:trf\s+to|transferred\s+to|transfer\s+from|credited\s+by)\s+([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:Ref\s*no|Refno|Ref\b|on\b|If\s+not|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isSbi =
        senderMatch.normalizedCode.contains('SBI') ||
        body.toUpperCase().contains('DEAR UPI USER') ||
        body.toUpperCase().contains('SBI');
    if (!isSbi) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final trfMatch = _trfToRegex.firstMatch(body);
    final rawPayee = trfMatch?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.83;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'State Bank of India',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for ICICI Bank (`ICICIB`, `ICICI`) UPI SMS.
class IciciUpiStrategy extends BankParsingStrategy {
  /// Creates an [IciciUpiStrategy].
  const IciciUpiStrategy();

  @override
  String get id => 'icici_upi';

  static final RegExp _iciciPayeeRegex = RegExp(
    r'(?:Info\s*:\s*UPI/[A-Za-z0-9]+/|;\s*|credited\s+to\s+|from\s+UPI/[A-Za-z0-9]+/)([A-Za-z0-9.\-_@ ]+?)(?=\s*(?:\.|UPI|Ref|IMPS|Avl|\(|$))',
    caseSensitive: false,
  );

  static final RegExp _iciciTailPayeeRegex = RegExp(
    r';\s*([A-Za-z0-9.\-_ ]+?)\s+credited\.',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isIcici =
        senderMatch.normalizedCode.contains('ICICI') ||
        body.toUpperCase().contains('ICICI BANK');
    if (!isIcici) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final tailMatch = _iciciTailPayeeRegex.firstMatch(body);
    final payeeMatch = _iciciPayeeRegex.firstMatch(body);
    final rawPayee = tailMatch?.group(1) ?? payeeMatch?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.82;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'ICICI Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for Axis Bank (`AXISBK`, `AXIS`) UPI SMS.
class AxisUpiStrategy extends BankParsingStrategy {
  /// Creates an [AxisUpiStrategy].
  const AxisUpiStrategy();

  @override
  String get id => 'axis_upi';

  static final RegExp _axisSlashRegex = RegExp(
    r'UPI/(?:P2[AM]/)?\d{12}/([A-Za-z0-9.\-_@ ]+)',
    caseSensitive: false,
  );

  static final RegExp _axisToRegex = RegExp(
    r'(?:to|from)\s+(?:VPA\s+)?([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:on\b|UPI|Ref|Not\s+you|Avl|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isAxis =
        senderMatch.normalizedCode.contains('AXIS') ||
        body.toUpperCase().contains('AXIS BANK');
    if (!isAxis) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final slashMatch = _axisSlashRegex.firstMatch(body);
    final toMatch = _axisToRegex.firstMatch(body);
    final rawPayee = slashMatch?.group(1) ?? toMatch?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.82;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'Axis Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for Kotak Mahindra Bank (`KOTAKB`, `KOTAK`) UPI SMS.
class KotakUpiStrategy extends BankParsingStrategy {
  /// Creates a [KotakUpiStrategy].
  const KotakUpiStrategy();

  @override
  String get id => 'kotak_upi';

  static final RegExp _kotakToRegex = RegExp(
    r'(?:to|from)\s+([a-zA-Z0-9.\-_]+@[a-zA-Z0-9]+|[A-Za-z0-9.\-_ ]+?)(?=\s+(?:on\b|UPI\s*Ref|Ref|via\b|Not\s+you|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isKotak =
        senderMatch.normalizedCode.contains('KOTAK') ||
        body.toUpperCase().contains('KOTAK');
    if (!isKotak) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final toMatch = _kotakToRegex.firstMatch(body);
    final rawPayee = toMatch?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.82;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'Kotak Mahindra Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for PNB, Bank of Baroda, and Canara Bank UPI SMS formats.
class PnbBobCanaraUpiStrategy extends BankParsingStrategy {
  /// Creates a [PnbBobCanaraUpiStrategy].
  const PnbBobCanaraUpiStrategy();

  @override
  String get id => 'pnb_bob_canara_upi';

  static final RegExp _payeeRegex = RegExp(
    r'(?:to|trf\s+to|towards|credited\s+by)\s+(?:VPA\s+)?([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:on\b|Ref|UPI|RRN|Avl|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final code = senderMatch.normalizedCode;
    final upper = body.toUpperCase();
    String? bank;
    if (code.contains('PNB') || upper.contains('PNB')) {
      bank = 'Punjab National Bank';
    } else if (code.contains('BOB') || upper.contains('BANK OF BARODA')) {
      bank = 'Bank of Baroda';
    } else if (code.contains('CAN') || upper.contains('CANARA')) {
      bank = 'Canara Bank';
    }
    if (bank == null) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);
    final rawPayee = _payeeRegex.firstMatch(body)?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.81;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: bank,
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for IDFC First, Yes Bank, IndusInd, Union, and Federal Bank UPI SMS.
class IdfcYesIndusStrategy extends BankParsingStrategy {
  /// Creates an [IdfcYesIndusStrategy].
  const IdfcYesIndusStrategy();

  @override
  String get id => 'idfc_yes_indus_upi';

  static final RegExp _payeeRegex = RegExp(
    r'(?:to|paid\s+to|trf\s+to|from)\s+(?:VPA\s+)?([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:on\b|Ref|UPI|RRN|Avl|via|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final code = senderMatch.normalizedCode;
    final upper = body.toUpperCase();
    String? bank;
    if (code.contains('IDFC') || upper.contains('IDFC')) {
      bank = 'IDFC First Bank';
    } else if (code.contains('YES') || upper.contains('YES BANK')) {
      bank = 'Yes Bank';
    } else if (code.contains('INDUS') || upper.contains('INDUSIND')) {
      bank = 'IndusInd Bank';
    } else if (code.contains('FED') || upper.contains('FEDERAL BANK')) {
      bank = 'Federal Bank';
    } else if (code.contains('UNION') || upper.contains('UNION BANK')) {
      bank = 'Union Bank of India';
    }
    if (bank == null) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);
    final rawPayee = _payeeRegex.firstMatch(body)?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.81;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: bank,
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Strategy for Paytm Payments Bank & wallet UPI (`PAYTMB`, `PYTM`).
class PaytmBankUpiStrategy extends BankParsingStrategy {
  /// Creates a [PaytmBankUpiStrategy].
  const PaytmBankUpiStrategy();

  @override
  String get id => 'paytm_upi';

  static final RegExp _paytmPayeeRegex = RegExp(
    r'(?:paid\s+to|sent\s+to|to)\s+([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:using|via|from|on\b|UPI|Ref|RRN|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final isPaytm =
        senderMatch.normalizedCode.contains('PAYTM') ||
        senderMatch.normalizedCode.contains('PYTM') ||
        body.toUpperCase().contains('PAYTM PAYMENTS BANK');
    if (!isPaytm) return null;

    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);
    final rawPayee = _paytmPayeeRegex.firstMatch(body)?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.82;
    if (upiRef != null) confidence += 0.10;
    if (rawPayee != null || vpa != null) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.99),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: 'Paytm Payments Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}

/// Generic fallback UPI SMS strategy for all other Indian banks and formats.
class GenericUpiFallbackStrategy extends BankParsingStrategy {
  /// Creates a [GenericUpiFallbackStrategy].
  const GenericUpiFallbackStrategy();

  @override
  String get id => 'generic_upi_fallback';

  static final RegExp _genericPayeeRegex = RegExp(
    r'(?:to|trf\s+to|paid\s+to|at|towards|from)\s+(?:VPA\s+)?([A-Za-z0-9.\-_@ ]+?)(?=\s+(?:on\b|via\b|using\b|UPI|Ref|RRN|Avl|\(|$))',
    caseSensitive: false,
  );

  @override
  StrategyCandidate? tryParse({
    required String body,
    required SenderMatchResult senderMatch,
    required ParsedTransactionType type,
    required int smsTimestampMs,
  }) {
    final amount = ParsingExtractors.extractAmountPaise(body);
    if (amount == null) return null;

    final vpa = ParsingExtractors.extractVpa(body);
    final upiRef = ParsingExtractors.extractUpiRef(body);
    final accountLast4 = ParsingExtractors.extractAccountLast4(body);
    final date = ParsingExtractors.extractDate(body, smsTimestampMs);

    final lower = body.toLowerCase();
    final hasUpiMarker =
        lower.contains('upi') ||
        vpa != null ||
        upiRef != null ||
        lower.contains('trf to') ||
        lower.contains('vpa');

    if (!hasUpiMarker) return null;

    final rawPayee = _genericPayeeRegex.firstMatch(body)?.group(1);
    final payee = ParsingExtractors.cleanPayeeName(rawPayee, vpa: vpa);

    var confidence = 0.65;
    if (upiRef != null) confidence += 0.12;
    if (vpa != null) confidence += 0.08;
    if (senderMatch.isKnownBank) confidence += 0.05;

    return StrategyCandidate(
      strategyId: id,
      confidence: confidence.clamp(0.0, 0.90),
      amountPaise: amount,
      payeeName: payee,
      payeeVpa: vpa,
      bank: senderMatch.bankName ?? 'UPI Bank',
      accountLast4: accountLast4,
      upiRef: upiRef,
      transactionDate: date,
    );
  }
}
