import '../../core/utils/currency_formatter.dart';
import '../entities/category_entity.dart';
import '../entities/transaction_entity.dart';

/// Generates automated natural-language spending insights from aggregated SQL
/// metrics.
class InsightGenerator {
  const InsightGenerator._();

  static const List<String> _weekdayNames = <String>[
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// Computes actionable spending insights comparing [currentCategories] against
  /// [previousCategories] and inspecting [weekdayTotals].
  static List<SpendingInsight> generate({
    required List<CategorySpend> currentCategories,
    required List<CategorySpend> previousCategories,
    required Map<int, int> weekdayTotals,
    required bool indianGrouping,
  }) {
    final insights = <SpendingInsight>[];
    final prevByCat = <int, CategorySpend>{
      for (final c in previousCategories) c.categoryId: c,
    };

    // 1. Largest category MoM change
    CategorySpend? biggestMover;
    double biggestAbsPct = 0;
    double biggestSignedPct = 0;
    for (final cur in currentCategories) {
      final prev = prevByCat[cur.categoryId];
      if (prev == null || prev.totalPaise <= 0) continue;
      final pct = ((cur.totalPaise - prev.totalPaise) / prev.totalPaise) * 100;
      if (pct.abs() > biggestAbsPct && pct.abs() >= 10) {
        biggestAbsPct = pct.abs();
        biggestSignedPct = pct;
        biggestMover = cur;
      }
    }
    if (biggestMover != null) {
      final up = biggestSignedPct > 0;
      insights.add(
        SpendingInsight(
          title:
              'You spent ${biggestSignedPct.abs().round()}% ${up ? 'more' : 'less'} on ${biggestMover.name} than last period',
          subtitle:
              '${CurrencyFormatter.formatPaise(biggestMover.totalPaise, useIndianGrouping: indianGrouping, showDecimals: false)} across ${biggestMover.count} payments',
          icon: biggestMover.icon,
          isPositive: !up,
          isWarning: up && biggestSignedPct >= 25,
        ),
      );
    }

    // 2. Biggest spend day of week
    if (weekdayTotals.isNotEmpty) {
      var bestDay = 0;
      var bestSpend = -1;
      for (final entry in weekdayTotals.entries) {
        if (entry.value > bestSpend) {
          bestSpend = entry.value;
          bestDay = entry.key;
        }
      }
      if (bestSpend > 0 && bestDay >= 0 && bestDay < _weekdayNames.length) {
        insights.add(
          SpendingInsight(
            title: 'Biggest spend day: ${_weekdayNames[bestDay]}',
            subtitle:
                '${CurrencyFormatter.formatPaise(bestSpend, useIndianGrouping: indianGrouping, showDecimals: false)} spent on ${_weekdayNames[bestDay]}s',
            icon: '📅',
          ),
        );
      }
    }

    // 3. Weekend share vs weekday share
    final totalAllDays = weekdayTotals.values.fold<int>(0, (a, b) => a + b);
    if (totalAllDays > 0) {
      final weekendSpend =
          (weekdayTotals[0] ?? 0) + (weekdayTotals[6] ?? 0);
      final weekendPct = ((weekendSpend / totalAllDays) * 100).round();
      if (weekendPct >= 35) {
        insights.add(
          SpendingInsight(
            title: 'Weekends drive $weekendPct% of your UPI spend',
            subtitle:
                '${CurrencyFormatter.formatPaise(weekendSpend, useIndianGrouping: indianGrouping, showDecimals: false)} on Saturdays & Sundays',
            icon: '✨',
          ),
        );
      }
    }

    return insights;
  }
}

/// Detects recurring UPI payments (same payee and similar amount at regular
/// weekly, biweekly, or monthly intervals).
class RecurringPaymentDetector {
  const RecurringPaymentDetector._();

  /// Analyzes [transactions] and returns detected recurring payment patterns.
  static List<RecurringPaymentEntity> detect(
    List<TransactionEntity> transactions,
  ) {
    final debits = transactions
        .where((t) => !t.isHidden && t.type == TransactionType.debit)
        .toList(growable: false);

    final byPayee = <String, List<TransactionEntity>>{};
    for (final tx in debits) {
      final key = tx.effectivePayeeName.trim().toLowerCase();
      if (key.isEmpty) continue;
      byPayee.putIfAbsent(key, () => <TransactionEntity>[]).add(tx);
    }

    final detected = <RecurringPaymentEntity>[];
    for (final group in byPayee.values) {
      if (group.length < 2) continue;

      final sorted = List<TransactionEntity>.from(group)
        ..sort((a, b) => a.smsTimestamp.compareTo(b.smsTimestamp));

      // Check amount consistency (±15% of median amount)
      final amounts = sorted.map((t) => t.amountPaise).toList()..sort();
      final medianAmount = amounts[amounts.length ~/ 2];
      if (medianAmount <= 0) continue;

      final consistent = sorted.where((t) {
        final diffRatio = (t.amountPaise - medianAmount).abs() / medianAmount;
        return diffRatio <= 0.15;
      }).toList(growable: false);

      if (consistent.length < 2) continue;

      final intervals = <int>[];
      for (var i = 1; i < consistent.length; i++) {
        final days = consistent[i]
            .smsTimestamp
            .difference(consistent[i - 1].smsTimestamp)
            .inDays;
        if (days >= 5) {
          intervals.add(days);
        }
      }
      if (intervals.isEmpty) continue;

      intervals.sort();
      final medianInterval = intervals[intervals.length ~/ 2];

      // Recognize weekly (5..9d), biweekly (12..16d), monthly (25..35d),
      // or quarterly (80..98d) cadences.
      final isRegular =
          (medianInterval >= 5 && medianInterval <= 9) ||
          (medianInterval >= 12 && medianInterval <= 16) ||
          (medianInterval >= 25 && medianInterval <= 35) ||
          (medianInterval >= 80 && medianInterval <= 98);
      if (!isRegular) continue;

      final avgAmount = (consistent
                  .map((t) => t.amountPaise)
                  .fold<int>(0, (a, b) => a + b) /
              consistent.length)
          .round();
      final last = consistent.last;
      detected.add(
        RecurringPaymentEntity(
          payeeName: last.effectivePayeeName,
          averageAmountPaise: avgAmount,
          intervalDays: medianInterval,
          occurrences: consistent.length,
          lastPaidAt: last.smsTimestamp,
          nextExpectedAt: last.smsTimestamp.add(Duration(days: medianInterval)),
          categoryName: last.categoryName,
          categoryIcon: last.categoryIcon,
        ),
      );
    }

    detected.sort((a, b) => b.occurrences.compareTo(a.occurrences));
    return detected;
  }
}
