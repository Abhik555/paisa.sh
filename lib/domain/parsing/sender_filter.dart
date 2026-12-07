/// Result of evaluating an SMS sender header against Indian bank/wallet codes.
class SenderMatchResult {
  /// Creates a [SenderMatchResult].
  const SenderMatchResult({
    required this.isKnownBank,
    required this.normalizedCode,
    this.bankName,
  });

  /// Whether the sender matched a known bank or wallet code.
  final bool isKnownBank;

  /// Uppercase stripped sender fragment (e.g. `HDFCBK`).
  final String normalizedCode;

  /// Canonical display name of the bank/wallet if matched.
  final String? bankName;
}

/// Filters Indian DLT SMS sender IDs (`VM-HDFCBK`, `AX-SBIUPI`, etc.) and maps
/// them to canonical bank names.
class SenderFilter {
  /// Creates a [SenderFilter] with optional custom sender codes.
  const SenderFilter({
    Map<String, String>? customSenderBankMap,
  }) : _customMap = customSenderBankMap;

  final Map<String, String>? _customMap;

  /// Default DLT bank/wallet sender map.
  static const Map<String, String> defaultSenderBankMap = <String, String>{
    'HDFCBK': 'HDFC Bank',
    'HDFC': 'HDFC Bank',
    'SBIUPI': 'State Bank of India',
    'SBIPSG': 'State Bank of India',
    'SBIINB': 'State Bank of India',
    'ATMSBI': 'State Bank of India',
    'CBSSBI': 'State Bank of India',
    'SBI': 'State Bank of India',
    'ICICIB': 'ICICI Bank',
    'ICICI': 'ICICI Bank',
    'AXISBK': 'Axis Bank',
    'AXIS': 'Axis Bank',
    'KOTAKB': 'Kotak Mahindra Bank',
    'KOTAK': 'Kotak Mahindra Bank',
    'PNBSMS': 'Punjab National Bank',
    'PNB': 'Punjab National Bank',
    'BOBTXN': 'Bank of Baroda',
    'BOB': 'Bank of Baroda',
    'CANBNK': 'Canara Bank',
    'CANARA': 'Canara Bank',
    'IDFCFB': 'IDFC First Bank',
    'IDFC': 'IDFC First Bank',
    'YESBNK': 'Yes Bank',
    'YESBK': 'Yes Bank',
    'INDUSB': 'IndusInd Bank',
    'INDUS': 'IndusInd Bank',
    'PAYTMB': 'Paytm Payments Bank',
    'PYTM': 'Paytm Payments Bank',
    'UNIONB': 'Union Bank of India',
    'UBI': 'Union Bank of India',
    'IOBCHN': 'Indian Overseas Bank',
    'FEDBNK': 'Federal Bank',
    'FEDRAL': 'Federal Bank',
    'RBLBNK': 'RBL Bank',
    'SCBANK': 'Standard Chartered',
    'CITIBK': 'Citibank',
    'HSBCBK': 'HSBC India',
    'AIRTPB': 'Airtel Payments Bank',
    'JIOPB': 'Jio Payments Bank',
    'AUFB': 'AU Small Finance Bank',
    'KARB': 'Karnataka Bank',
    'SIBSMS': 'South Indian Bank',
    'MAHABK': 'Bank of Maharashtra',
    'CENTBK': 'Central Bank of India',
    'UCOBNK': 'UCO Bank',
    'BANDHN': 'Bandhan Bank',
    'GPAY': 'Google Pay',
    'PHONEP': 'PhonePe',
  };

  /// Matches [rawSender] (e.g. `VM-HDFCBK` or `AD-SBIUPI-S`) against known codes.
  SenderMatchResult match(String rawSender) {
    final upper = rawSender.trim().toUpperCase();
    // Strip standard 2-letter TRAI DLT prefix (`VM-`, `AX-`, `JD-`, etc.)
    // and optional trailing service suffix (`-S`, `-T`, `-P`, `-G`).
    var cleaned = upper.replaceFirst(RegExp(r'^[A-Z]{2}-'), '');
    cleaned = cleaned.replaceFirst(RegExp(r'-[STPG]$'), '');
    final alphaNum = cleaned.replaceAll(RegExp(r'[^A-Z0-9]'), '');

    final map = _customMap ?? defaultSenderBankMap;
    // Match longer codes first (e.g. `HDFCBK` before `HDFC`).
    final keys = map.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final code in keys) {
      if (alphaNum == code || alphaNum.contains(code)) {
        return SenderMatchResult(
          isKnownBank: true,
          normalizedCode: code,
          bankName: map[code],
        );
      }
    }

    return SenderMatchResult(
      isKnownBank: false,
      normalizedCode: alphaNum.isEmpty ? upper : alphaNum,
    );
  }
}
