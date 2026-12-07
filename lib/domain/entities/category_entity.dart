import 'package:flutter/foundation.dart';

/// Category domain model.
@immutable
class CategoryEntity {
  /// Creates a [CategoryEntity].
  const CategoryEntity({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isDefault,
    required this.sortOrder,
  });

  /// Primary key ID.
  final int id;

  /// Category display name.
  final String name;

  /// Emoji or icon glyph.
  final String icon;

  /// ARGB color value.
  final int color;

  /// Whether shipped as a built-in default category.
  final bool isDefault;

  /// Display sort order.
  final int sortOrder;
}

/// Auto-categorization rule matching a keyword or VPA to a category.
@immutable
class CategoryRuleEntity {
  /// Creates a [CategoryRuleEntity].
  const CategoryRuleEntity({
    required this.id,
    required this.keywordOrVpa,
    required this.categoryId,
    required this.categoryName,
    required this.priority,
  });

  /// Primary key ID.
  final int id;

  /// Keyword or VPA fragment.
  final String keywordOrVpa;

  /// Target category ID.
  final int categoryId;

  /// Target category display name.
  final String categoryName;

  /// Rule priority (higher wins).
  final int priority;
}

/// User-defined display alias for a raw payee string.
@immutable
class PayeeAliasEntity {
  /// Creates a [PayeeAliasEntity].
  const PayeeAliasEntity({
    required this.rawName,
    required this.displayName,
  });

  /// Original extracted payee name or VPA.
  final String rawName;

  /// Custom display label.
  final String displayName;
}

/// Monthly overall or per-category spending budget.
@immutable
class BudgetEntity {
  /// Creates a [BudgetEntity].
  const BudgetEntity({
    required this.id,
    required this.limitPaise,
    required this.spentPaise,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.alert80Enabled = true,
    this.alert100Enabled = true,
  });

  /// Primary key ID.
  final int id;

  /// `null` for overall monthly budget, or category ID for category budget.
  final int? categoryId;

  /// Category name if per-category.
  final String? categoryName;

  /// Category icon if per-category.
  final String? categoryIcon;

  /// Category ARGB color if per-category.
  final int? categoryColor;

  /// Monthly budget limit in paise.
  final int limitPaise;

  /// Current month spend in paise.
  final int spentPaise;

  /// Whether 80% threshold alert is active.
  final bool alert80Enabled;

  /// Whether 100% threshold alert is active.
  final bool alert100Enabled;

  /// Usage ratio (`0.0` to `1.0+`).
  double get progress => limitPaise <= 0 ? 0.0 : spentPaise / limitPaise;

  /// Whether usage has crossed 80%.
  bool get isWarning80 => progress >= 0.80 && progress < 1.0 && alert80Enabled;

  /// Whether usage has reached or exceeded 100%.
  bool get isExceeded100 => progress >= 1.0 && alert100Enabled;
}

/// Detected recurring UPI payment pattern.
@immutable
class RecurringPaymentEntity {
  /// Creates a [RecurringPaymentEntity].
  const RecurringPaymentEntity({
    required this.payeeName,
    required this.averageAmountPaise,
    required this.intervalDays,
    required this.occurrences,
    required this.lastPaidAt,
    required this.nextExpectedAt,
    required this.categoryName,
    required this.categoryIcon,
  });

  /// Merchant or payee name.
  final String payeeName;

  /// Average recurring amount in paise.
  final int averageAmountPaise;

  /// Median cadence in days (e.g. ~30 for monthly, ~7 for weekly).
  final int intervalDays;

  /// Number of matching occurrences detected.
  final int occurrences;

  /// Date of most recent payment.
  final DateTime lastPaidAt;

  /// Predicted next payment date.
  final DateTime nextExpectedAt;

  /// Category name.
  final String categoryName;

  /// Category icon.
  final String categoryIcon;
}

/// Automatically generated spending insight card data.
@immutable
class SpendingInsight {
  /// Creates a [SpendingInsight].
  const SpendingInsight({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isPositive = false,
    this.isWarning = false,
  });

  /// Headline insight (e.g. `"Food & Dining up 32% vs last month"`).
  final String title;

  /// Supporting metric detail.
  final String subtitle;

  /// Emoji or badge icon.
  final String icon;

  /// Green highlight when spending dropped or savings improved.
  final bool isPositive;

  /// Amber/red highlight for unusual spikes.
  final bool isWarning;
}

/// Saved transaction filter preset.
@immutable
class FilterPresetEntity {
  /// Creates a [FilterPresetEntity].
  const FilterPresetEntity({
    required this.id,
    required this.name,
    required this.filterJson,
    required this.createdAt,
  });

  /// Preset ID.
  final int id;

  /// User-assigned preset name.
  final String name;

  /// Serialized filter JSON.
  final String filterJson;

  /// Creation timestamp.
  final DateTime createdAt;
}
