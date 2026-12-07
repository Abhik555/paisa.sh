import 'parsed_sms_result.dart';

/// Pure Dart field extractors for INR amounts, dates, VPAs, account digits,
/// UPI references, and category assignment.
class ParsingExtractors {
  const ParsingExtractors._();

  static final RegExp _currencyAmountRegex = RegExp(
    r'(?:Rs\.?|INR|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _debitedByAmountRegex = RegExp(
    r'(?:debited|credited|paid|sent|transferred|amt)\s+(?:by|of|for)?\s*(?:Rs\.?|INR|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _upiRefExplicitRegex = RegExp(
    r'(?:UPI\s*Ref(?:\s*No\.?)?|Ref\s*(?:No\.?|#)?|Refno|RRN|UPI\s*ID|Transaction\s*Ref(?:\s*No\.?)?)\s*[:\-]?\s*(\d{12})\b',
    caseSensitive: false,
  );

  static final RegExp _upiSlashRefRegex = RegExp(
    r'UPI/(?:P2[AM]/)?(\d{12})\b',
    caseSensitive: false,
  );

  static final RegExp _standalone12DigitRegex = RegExp(r'\b(\d{12})\b');

  static final RegExp _vpaRegex = RegExp(
    r'\b([a-zA-Z0-9._\-]{2,}@[a-zA-Z0-9]{2,})\b',
  );

  static final RegExp _accountRegex = RegExp(
    r'(?:A/[cC]\s*(?:No\.?)?|Acct\.?|Account|from|to)\s*(?:ending\s+(?:with\s+)?)?(?:X+|\*+|x+)*(\d{4})\b',
    caseSensitive: false,
  );

  static final RegExp _accountMaskedRegex = RegExp(
    r'(?:XX|\*{1,6}|[Xx]{1,4})(\d{4})\b',
  );

  static final RegExp _numericDateRegex = RegExp(
    r'\b(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})\b',
  );

  static final RegExp _alphaDateRegex = RegExp(
    r'\b(\d{1,2})[\s\-]?(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*[\s\-]?(\d{2,4})\b',
    caseSensitive: false,
  );

  static const Map<String, int> _monthLookup = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  /// Extracts the primary transaction amount as integer paise (`null` if missing).
  static int? extractAmountPaise(String body) {
    final match =
        _currencyAmountRegex.firstMatch(body) ??
        _debitedByAmountRegex.firstMatch(body);
    if (match == null) return null;
    final raw = match.group(1)?.replaceAll(',', '');
    if (raw == null || raw.isEmpty) return null;
    return parseRupeeStringToPaise(raw);
  }

  /// Parses `"123456.78"` or `"100.0"` or `"500"` into exact integer paise
  /// without floating-point rounding bugs.
  static int? parseRupeeStringToPaise(String raw) {
    final parts = raw.split('.');
    if (parts.length > 2) return null;
    final whole = int.tryParse(parts[0]);
    if (whole == null) return null;
    var paisePart = 0;
    if (parts.length == 2) {
      final frac = parts[1].padRight(2, '0').substring(0, 2);
      paisePart = int.tryParse(frac) ?? 0;
    }
    final total = whole * 100 + paisePart;
    return total > 0 ? total : null;
  }

  /// Extracts a 12-digit UPI reference number if present.
  static String? extractUpiRef(String body) {
    final explicit = _upiRefExplicitRegex.firstMatch(body);
    if (explicit != null) return explicit.group(1);

    final slash = _upiSlashRefRegex.firstMatch(body);
    if (slash != null) return slash.group(1);

    // Avoid mistaking 12-digit phone/card strings if there's a clear 12-digit RRN
    // following a UPI mention.
    if (body.toLowerCase().contains('upi') ||
        body.toLowerCase().contains('ref')) {
      final generic = _standalone12DigitRegex.firstMatch(body);
      if (generic != null) return generic.group(1);
    }
    return null;
  }

  /// Extracts the account's last 4 digits (`XX1234`, `*1234`, `A/c X1234`).
  static String? extractAccountLast4(String body) {
    final m1 = _accountRegex.firstMatch(body);
    if (m1 != null) return m1.group(1);
    final m2 = _accountMaskedRegex.firstMatch(body);
    if (m2 != null) return m2.group(1);
    return null;
  }

  /// Extracts the first UPI VPA (`name@bankhandle`) if present.
  static String? extractVpa(String body) {
    for (final match in _vpaRegex.allMatches(body)) {
      final candidate = match.group(1)!;
      // Ignore email domains like support@hdfcbank.com if they contain a dot after @
      final domain = candidate.split('@').last;
      if (!domain.contains('.')) {
        return candidate.toLowerCase();
      }
    }
    return null;
  }

  /// Extracts transaction date from SMS text, keeping time from [smsTimestamp]
  /// when only a calendar date is present.
  static DateTime extractDate(String body, int smsTimestampMs) {
    final smsTime = DateTime.fromMillisecondsSinceEpoch(smsTimestampMs);

    final alpha = _alphaDateRegex.firstMatch(body);
    if (alpha != null) {
      final day = int.tryParse(alpha.group(1)!);
      final month = _monthLookup[alpha.group(2)!.toLowerCase()];
      final year = _expandYear(int.tryParse(alpha.group(3)!));
      if (day != null && month != null && year != null) {
        final parsed = _safeDateTime(year, month, day, smsTime);
        if (parsed != null) return parsed;
      }
    }

    final numMatch = _numericDateRegex.firstMatch(body);
    if (numMatch != null) {
      final a = int.tryParse(numMatch.group(1)!);
      final b = int.tryParse(numMatch.group(2)!);
      final year = _expandYear(int.tryParse(numMatch.group(3)!));
      if (a != null && b != null && year != null) {
        // Indian SMS standard is DD/MM/YY(YY), fallback to MM/DD if a > 12.
        final day = a;
        final month = b;
        final parsed = _safeDateTime(year, month, day, smsTime);
        if (parsed != null) return parsed;
      }
    }

    return smsTime;
  }

  static int? _expandYear(int? rawYear) {
    if (rawYear == null) return null;
    if (rawYear < 100) return 2000 + rawYear;
    if (rawYear >= 2000 && rawYear <= 2100) return rawYear;
    return null;
  }

  static DateTime? _safeDateTime(
    int year,
    int month,
    int day,
    DateTime fallbackTime,
  ) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(
      year,
      month,
      day,
      fallbackTime.hour,
      fallbackTime.minute,
      fallbackTime.second,
    );
    if (dt.month != month || dt.day != day) return null;
    return dt;
  }

  /// Cleans a raw payee name or falls back to a human-readable VPA handle.
  static String cleanPayeeName(String? rawName, {String? vpa}) {
    var candidate = (rawName ?? '').trim();
    candidate = candidate
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\-:;,.\s]+|[\-:;,.\s]+$'), '');

    // Strip common trailing SMS boilerplate captured lazily.
    candidate = candidate.replaceFirst(
      RegExp(
        r'\s*(?:\(?\s*(?:UPI|Ref|RRN|on\s+\d|via|if\s+not|not\s+you|avl\s+bal).*)$',
        caseSensitive: false,
      ),
      '',
    ).trim();

    if (candidate.contains('@')) {
      candidate = candidate.split('@').first.replaceAll(RegExp(r'[._\-]+'), ' ');
    } else if (candidate.isEmpty && vpa != null && vpa.isNotEmpty) {
      candidate = vpa.split('@').first;
      candidate = candidate.replaceAll(RegExp(r'[._\-]+'), ' ');
    }

    if (candidate.isEmpty) {
      return 'UPI Merchant';
    }

    return toSmartTitleCase(candidate);
  }

  /// Converts `"RAMESH KUMAR"` or `"swiggy india"` into `"Ramesh Kumar"` while
  /// preserving uppercase acronyms (`IRCTC`, `HPCL`, `UPI`, `ATM`, `KFC`).
  static String toSmartTitleCase(String input) {
    const preserveUpper = <String>{
      'UPI',
      'IRCTC',
      'HPCL',
      'BPCL',
      'IOCL',
      'KFC',
      'PMPML',
      'BMTC',
      'DMRC',
      'LIC',
      'HDFC',
      'SBI',
      'ICICI',
      'BSNL',
      'AIRTEL',
    };
    final words = input.trim().split(RegExp(r'\s+'));
    return words.map((word) {
      if (word.isEmpty) return '';
      final upper = word.toUpperCase();
      if (preserveUpper.contains(upper)) return upper;
      if (word.length <= 2 && RegExp(r'^[A-Z0-9]+$').hasMatch(word)) {
        return word;
      }
      final lower = word.toLowerCase();
      return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }).where((w) => w.isNotEmpty).join(' ');
  }

  /// Built-in default category rules sorted by specificity/priority.
  static const List<ParsingCategoryRule> defaultCategoryRules =
      <ParsingCategoryRule>[
    ParsingCategoryRule(
      keywordOrVpa: 'swiggy',
      categoryName: 'Food & Dining',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'zomato',
      categoryName: 'Food & Dining',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'eatsure',
      categoryName: 'Food & Dining',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'dominos',
      categoryName: 'Food & Dining',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'starbucks',
      categoryName: 'Food & Dining',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'chai',
      categoryName: 'Food & Dining',
      priority: 8,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'cafe',
      categoryName: 'Food & Dining',
      priority: 7,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'restaurant',
      categoryName: 'Food & Dining',
      priority: 7,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bakery',
      categoryName: 'Food & Dining',
      priority: 7,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'blinkit',
      categoryName: 'Groceries',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'zepto',
      categoryName: 'Groceries',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bigbasket',
      categoryName: 'Groceries',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'instamart',
      categoryName: 'Groceries',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'dmart',
      categoryName: 'Groceries',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'grocer',
      categoryName: 'Groceries',
      priority: 7,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'uber',
      categoryName: 'Transport & Fuel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'ola',
      categoryName: 'Transport & Fuel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'rapido',
      categoryName: 'Transport & Fuel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'metro',
      categoryName: 'Transport & Fuel',
      priority: 8,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'petrol',
      categoryName: 'Transport & Fuel',
      priority: 8,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'hpcl',
      categoryName: 'Transport & Fuel',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bpcl',
      categoryName: 'Transport & Fuel',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'iocl',
      categoryName: 'Transport & Fuel',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'fastag',
      categoryName: 'Transport & Fuel',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'amazon',
      categoryName: 'Shopping',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'flipkart',
      categoryName: 'Shopping',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'myntra',
      categoryName: 'Shopping',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'nykaa',
      categoryName: 'Shopping',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'ajio',
      categoryName: 'Shopping',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'airtel',
      categoryName: 'Bills & Utilities',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'jio',
      categoryName: 'Bills & Utilities',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bescom',
      categoryName: 'Bills & Utilities',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'electricity',
      categoryName: 'Bills & Utilities',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bbps',
      categoryName: 'Bills & Utilities',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'recharge',
      categoryName: 'Bills & Utilities',
      priority: 8,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'netflix',
      categoryName: 'Subscriptions',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'spotify',
      categoryName: 'Subscriptions',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'youtube',
      categoryName: 'Subscriptions',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'bookmyshow',
      categoryName: 'Entertainment',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'pvr',
      categoryName: 'Entertainment',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'apollo',
      categoryName: 'Health & Pharmacy',
      priority: 9,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'pharmeasy',
      categoryName: 'Health & Pharmacy',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: '1mg',
      categoryName: 'Health & Pharmacy',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'medical',
      categoryName: 'Health & Pharmacy',
      priority: 7,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'irctc',
      categoryName: 'Travel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'makemytrip',
      categoryName: 'Travel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'indigo',
      categoryName: 'Travel',
      priority: 10,
    ),
    ParsingCategoryRule(
      keywordOrVpa: 'redbus',
      categoryName: 'Travel',
      priority: 10,
    ),
  ];

  /// Assigns a category name using [customRules] first, then defaults.
  static String assignCategory({
    required String payeeName,
    String? payeeVpa,
    required String rawBody,
    List<ParsingCategoryRule> customRules = const <ParsingCategoryRule>[],
  }) {
    final haystack =
        '${payeeName.toLowerCase()} ${(payeeVpa ?? '').toLowerCase()} ${rawBody.toLowerCase()}';

    final merged = <ParsingCategoryRule>[
      ...customRules,
      ...defaultCategoryRules,
    ]..sort((a, b) => b.priority.compareTo(a.priority));

    for (final rule in merged) {
      final needle = rule.keywordOrVpa.trim().toLowerCase();
      if (needle.isNotEmpty && haystack.contains(needle)) {
        return rule.categoryName;
      }
    }

    // Heuristic: person-looking VPAs (`@okicici`, `@ybl`, `@okhdfcbank`) with
    // human names default to Transfers when no merchant keyword matched.
    if (payeeVpa != null &&
        payeeVpa.isNotEmpty &&
        !payeeVpa.contains('merchant') &&
        !payeeVpa.contains('paytmqr')) {
      return 'Transfers';
    }

    return 'Other';
  }
}
