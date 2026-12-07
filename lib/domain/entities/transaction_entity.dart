import 'package:flutter/foundation.dart';

/// Transaction direction.
enum TransactionType {
  /// Outgoing spend.
  debit,

  /// Incoming receipt / refund.
  credit,
}

/// Supported transaction sorting orders.
enum TransactionSort {
  /// Most recent timestamp first.
  dateDesc,

  /// Oldest timestamp first.
  dateAsc,

  /// Highest amount first.
  amountDesc,

  /// Lowest amount first.
  amountAsc,

  /// Payee name A-Z.
  merchantAsc,

  /// Category name A-Z.
  categoryAsc,

  /// Most frequently transacted payees first.
  frequencyDesc,
}

/// Filter criteria applied to transaction queries and saved presets.
@immutable
class TransactionFilter {
  /// Creates a [TransactionFilter].
  const TransactionFilter({
    this.startDate,
    this.endDate,
    this.minAmountPaise,
    this.maxAmountPaise,
    this.categoryIds = const <int>{},
    this.banks = const <String>{},
    this.accountsLast4 = const <String>{},
    this.payeeQuery,
    this.tag,
    this.searchQuery,
    this.type,
    this.includeHidden = false,
    this.sort = TransactionSort.dateDesc,
  });

  /// Inclusive start date.
  final DateTime? startDate;

  /// Inclusive end date.
  final DateTime? endDate;

  /// Minimum amount in paise.
  final int? minAmountPaise;

  /// Maximum amount in paise.
  final int? maxAmountPaise;

  /// Selected category IDs.
  final Set<int> categoryIds;

  /// Selected bank names.
  final Set<String> banks;

  /// Selected account last-4 suffixes.
  final Set<String> accountsLast4;

  /// Exact or partial payee filter.
  final String? payeeQuery;

  /// Selected tag filter.
  final String? tag;

  /// Full-text search query across payee, note, and raw SMS.
  final String? searchQuery;

  /// Optional debit/credit filter.
  final TransactionType? type;

  /// Whether hidden transactions are shown.
  final bool includeHidden;

  /// Active sort order.
  final TransactionSort sort;

  /// Whether any non-default filter criteria is active.
  bool get hasActiveFilters =>
      startDate != null ||
      endDate != null ||
      minAmountPaise != null ||
      maxAmountPaise != null ||
      categoryIds.isNotEmpty ||
      banks.isNotEmpty ||
      accountsLast4.isNotEmpty ||
      (payeeQuery != null && payeeQuery!.isNotEmpty) ||
      (tag != null && tag!.isNotEmpty) ||
      (searchQuery != null && searchQuery!.isNotEmpty) ||
      type != null;

  /// Serializes this filter to JSON for saved presets.
  Map<String, Object?> toJson() => <String, Object?>{
    'startMs': startDate?.millisecondsSinceEpoch,
    'endMs': endDate?.millisecondsSinceEpoch,
    'minAmountPaise': minAmountPaise,
    'maxAmountPaise': maxAmountPaise,
    'categoryIds': categoryIds.toList(),
    'banks': banks.toList(),
    'accountsLast4': accountsLast4.toList(),
    'payeeQuery': payeeQuery,
    'tag': tag,
    'searchQuery': searchQuery,
    'type': type?.name,
    'includeHidden': includeHidden,
    'sort': sort.name,
  };

  /// Restores a [TransactionFilter] from JSON.
  factory TransactionFilter.fromJson(Map<String, Object?> json) {
    final startMs = json['startMs'] as int?;
    final endMs = json['endMs'] as int?;
    final typeName = json['type'] as String?;
    final sortName = json['sort'] as String?;
    return TransactionFilter(
      startDate: startMs != null
          ? DateTime.fromMillisecondsSinceEpoch(startMs)
          : null,
      endDate: endMs != null
          ? DateTime.fromMillisecondsSinceEpoch(endMs)
          : null,
      minAmountPaise: json['minAmountPaise'] as int?,
      maxAmountPaise: json['maxAmountPaise'] as int?,
      categoryIds: ((json['categoryIds'] as List<dynamic>?) ?? <dynamic>[])
          .whereType<int>()
          .toSet(),
      banks: ((json['banks'] as List<dynamic>?) ?? <dynamic>[])
          .whereType<String>()
          .toSet(),
      accountsLast4: ((json['accountsLast4'] as List<dynamic>?) ?? <dynamic>[])
          .whereType<String>()
          .toSet(),
      payeeQuery: json['payeeQuery'] as String?,
      tag: json['tag'] as String?,
      searchQuery: json['searchQuery'] as String?,
      type: typeName == null
          ? null
          : TransactionType.values.firstWhere(
              (t) => t.name == typeName,
              orElse: () => TransactionType.debit,
            ),
      includeHidden: json['includeHidden'] as bool? ?? false,
      sort: sortName == null
          ? TransactionSort.dateDesc
          : TransactionSort.values.firstWhere(
              (s) => s.name == sortName,
              orElse: () => TransactionSort.dateDesc,
            ),
    );
  }

  /// Returns a copy with updated fields.
  TransactionFilter copyWith({
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    int? minAmountPaise,
    bool clearMinAmount = false,
    int? maxAmountPaise,
    bool clearMaxAmount = false,
    Set<int>? categoryIds,
    Set<String>? banks,
    Set<String>? accountsLast4,
    String? payeeQuery,
    bool clearPayee = false,
    String? tag,
    bool clearTag = false,
    String? searchQuery,
    bool clearSearch = false,
    TransactionType? type,
    bool clearType = false,
    bool? includeHidden,
    TransactionSort? sort,
  }) {
    return TransactionFilter(
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      minAmountPaise: clearMinAmount
          ? null
          : (minAmountPaise ?? this.minAmountPaise),
      maxAmountPaise: clearMaxAmount
          ? null
          : (maxAmountPaise ?? this.maxAmountPaise),
      categoryIds: categoryIds ?? this.categoryIds,
      banks: banks ?? this.banks,
      accountsLast4: accountsLast4 ?? this.accountsLast4,
      payeeQuery: clearPayee ? null : (payeeQuery ?? this.payeeQuery),
      tag: clearTag ? null : (tag ?? this.tag),
      searchQuery: clearSearch ? null : (searchQuery ?? this.searchQuery),
      type: clearType ? null : (type ?? this.type),
      includeHidden: includeHidden ?? this.includeHidden,
      sort: sort ?? this.sort,
    );
  }
}

/// Enriched domain model for a persisted UPI transaction.
@immutable
class TransactionEntity {
  /// Creates a [TransactionEntity].
  const TransactionEntity({
    required this.id,
    required this.amountPaise,
    required this.type,
    required this.payeeName,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.smsSender,
    required this.rawBody,
    required this.smsTimestamp,
    required this.parsedAt,
    this.upiRef,
    this.dedupeHash,
    this.payeeVpa,
    this.bank,
    this.accountLast4,
    this.note,
    this.tags = const <String>[],
    this.displayAlias,
    this.isManualOverride = false,
    this.isHidden = false,
    this.simSlot,
  });

  /// Primary key ID.
  final int id;

  /// Unique 12-digit UPI RRN if available.
  final String? upiRef;

  /// SHA-256 fallback dedupe key.
  final String? dedupeHash;

  /// Amount in integer paise.
  final int amountPaise;

  /// Debit or credit.
  final TransactionType type;

  /// Extracted raw/cleaned payee name.
  final String payeeName;

  /// Optional user-assigned payee alias (`Chai Wala`).
  final String? displayAlias;

  /// Extracted VPA (`swiggy@okaxis`).
  final String? payeeVpa;

  /// Canonical bank name.
  final String? bank;

  /// Account last 4 digits.
  final String? accountLast4;

  /// Assigned category foreign key.
  final int categoryId;

  /// Resolved category display name.
  final String categoryName;

  /// Resolved category emoji/icon.
  final String categoryIcon;

  /// Resolved category ARGB color.
  final int categoryColor;

  /// Optional user note.
  final String? note;

  /// User tags.
  final List<String> tags;

  /// SMS sender header.
  final String smsSender;

  /// Raw SMS text.
  final String rawBody;

  /// Transaction timestamp.
  final DateTime smsTimestamp;

  /// Parse timestamp.
  final DateTime parsedAt;

  /// Whether manually added/overridden by user.
  final bool isManualOverride;

  /// Whether hidden from spending totals.
  final bool isHidden;

  /// Optional dual-SIM slot index.
  final int? simSlot;

  /// Effective title shown in UI (alias takes precedence).
  String get effectivePayeeName =>
      (displayAlias != null && displayAlias!.trim().isNotEmpty)
      ? displayAlias!.trim()
      : payeeName;
}

/// Aggregated dashboard metrics computed via SQL queries.
@immutable
class DashboardStats {
  /// Creates a [DashboardStats].
  const DashboardStats({
    required this.totalDebitPaise,
    required this.totalCreditPaise,
    required this.previousDebitPaise,
    required this.transactionCount,
    required this.averagePaise,
    required this.highestPaise,
    required this.dailyAveragePaise,
    required this.projectedMonthEndPaise,
    this.topCategoryName,
    this.topCategoryIcon,
    this.topCategoryPaise = 0,
    this.topPayeeName,
    this.topPayeePaise = 0,
  });

  /// Empty stats default.
  static const DashboardStats empty = DashboardStats(
    totalDebitPaise: 0,
    totalCreditPaise: 0,
    previousDebitPaise: 0,
    transactionCount: 0,
    averagePaise: 0,
    highestPaise: 0,
    dailyAveragePaise: 0,
    projectedMonthEndPaise: 0,
  );

  /// Total debit spend in paise for the selected period.
  final int totalDebitPaise;

  /// Total credit received in paise for the selected period.
  final int totalCreditPaise;

  /// Previous period debit spend for % delta.
  final int previousDebitPaise;

  /// Number of debit transactions in the period.
  final int transactionCount;

  /// Average spend per transaction in paise.
  final int averagePaise;

  /// Highest single debit transaction in paise.
  final int highestPaise;

  /// Daily average spend across active days in paise.
  final int dailyAveragePaise;

  /// Projected end-of-month spend in paise based on run rate.
  final int projectedMonthEndPaise;

  /// Highest spending category name.
  final String? topCategoryName;

  /// Highest spending category icon.
  final String? topCategoryIcon;

  /// Highest spending category total in paise.
  final int topCategoryPaise;

  /// Top merchant/payee name.
  final String? topPayeeName;

  /// Top merchant/payee spend in paise.
  final int topPayeePaise;

  /// Percentage change vs previous period (`null` if previous period is 0).
  double? get percentDeltaVsPrevious {
    if (previousDebitPaise <= 0) return null;
    return ((totalDebitPaise - previousDebitPaise) / previousDebitPaise) * 100.0;
  }
}

/// Aggregated spend per category.
@immutable
class CategorySpend {
  /// Creates a [CategorySpend].
  const CategorySpend({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.color,
    required this.totalPaise,
    required this.count,
  });

  /// Category ID.
  final int categoryId;

  /// Category name.
  final String name;

  /// Category icon/emoji.
  final String icon;

  /// Category ARGB color.
  final int color;

  /// Total spend in paise.
  final int totalPaise;

  /// Transaction count.
  final int count;
}

/// Aggregated daily spend bucket for charts and heatmaps.
@immutable
class DailySpendBucket {
  /// Creates a [DailySpendBucket].
  const DailySpendBucket({
    required this.day,
    required this.totalPaise,
    required this.count,
  });

  /// Calendar date (midnight local).
  final DateTime day;

  /// Total debit spend in paise.
  final int totalPaise;

  /// Transaction count.
  final int count;
}

/// Aggregated spend per merchant/payee.
@immutable
class MerchantSpendSummary {
  /// Creates a [MerchantSpendSummary].
  const MerchantSpendSummary({
    required this.payeeName,
    required this.totalPaise,
    required this.count,
    this.payeeVpa,
  });

  /// Payee display name.
  final String payeeName;

  /// Optional VPA.
  final String? payeeVpa;

  /// Total spend in paise.
  final int totalPaise;

  /// Transaction count.
  final int count;
}

/// Aggregated spend per bank and account suffix.
@immutable
class AccountSpendSummary {
  /// Creates an [AccountSpendSummary].
  const AccountSpendSummary({
    required this.bank,
    required this.accountLast4,
    required this.totalPaise,
    required this.count,
  });

  /// Bank name.
  final String bank;

  /// Last 4 digits.
  final String accountLast4;

  /// Total spend in paise.
  final int totalPaise;

  /// Transaction count.
  final int count;
}
