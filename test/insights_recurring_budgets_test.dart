import 'package:drift/native.dart';
import 'package:expense_tracker_glass/data/db/app_database.dart';
import 'package:expense_tracker_glass/data/repositories/category_budget_repository.dart';
import 'package:expense_tracker_glass/data/repositories/transaction_repository.dart';
import 'package:expense_tracker_glass/domain/entities/transaction_entity.dart';
import 'package:expense_tracker_glass/domain/parsing/parsing.dart';
import 'package:expense_tracker_glass/domain/usecases/insights_and_recurring_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('InsightGenerator detects category MoM % jump and top weekday', () {
    final insights = InsightGenerator.generate(
      currentCategories: const <CategorySpend>[
        CategorySpend(
          categoryId: 1,
          name: 'Food & Dining',
          icon: '🍔',
          color: 0xFFFF0000,
          totalPaise: 132000,
          count: 8,
        ),
      ],
      previousCategories: const <CategorySpend>[
        CategorySpend(
          categoryId: 1,
          name: 'Food & Dining',
          icon: '🍔',
          color: 0xFFFF0000,
          totalPaise: 100000,
          count: 6,
        ),
      ],
      weekdayTotals: const <int, int>{
        1: 20000,
        6: 90000,
      },
      indianGrouping: true,
    );

    expect(
      insights.any((i) => i.title.contains('32% more on Food & Dining')),
      isTrue,
    );
    expect(
      insights.any((i) => i.title.contains('Biggest spend day: Saturday')),
      isTrue,
    );
  });

  test('RecurringPaymentDetector finds monthly & weekly patterns and ignores one-offs', () {
    TransactionEntity mk(String payee, int paise, DateTime dt) =>
        TransactionEntity(
          id: dt.millisecondsSinceEpoch,
          amountPaise: paise,
          type: TransactionType.debit,
          payeeName: payee,
          categoryId: 1,
          categoryName: 'Subscriptions',
          categoryIcon: '🔁',
          categoryColor: 0xFF6366F1,
          smsSender: 'VM-HDFCBK',
          rawBody: 'raw',
          smsTimestamp: dt,
          parsedAt: dt,
        );

    final detected = RecurringPaymentDetector.detect(<TransactionEntity>[
      mk('Netflix', 64900, DateTime(2026, 9, 5)),
      mk('Netflix', 64900, DateTime(2026, 10, 5)),
      mk('Netflix', 64900, DateTime(2026, 11, 5)),
      mk('Random Shop', 12000, DateTime(2026, 11, 1)),
    ]);

    expect(detected.length, 1);
    expect(detected.first.payeeName, 'Netflix');
    expect(detected.first.intervalDays, inInclusiveRange(28, 31));
    expect(detected.first.occurrences, 3);
  });

  test('Budgets trigger 80% warning and 100% exceeded flags', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final txRepo = TransactionRepository(db);
    final catRepo = CategoryBudgetRepository(db);

    final now = DateTime.now();
    await txRepo.saveParsedTransactions(<ParsedUpiTransaction>[
      ParsedUpiTransaction(
        amountPaise: 85000,
        type: ParsedTransactionType.debit,
        payeeName: 'Swiggy',
        transactionDate: now,
        categoryName: 'Food & Dining',
        confidence: 0.95,
        strategyId: 'hdfc',
        dedupeHash: 'hash_b1',
        smsSender: 'VM-HDFCBK',
        rawBody: 'raw',
        smsTimestampMs: now.millisecondsSinceEpoch,
      ),
    ]);

    await catRepo.upsertBudget(limitPaise: 100000);
    final budgets85 = await catRepo.listBudgetsWithSpend(month: now);
    expect(budgets85.first.isWarning80, isTrue);
    expect(budgets85.first.isExceeded100, isFalse);

    await catRepo.upsertBudget(limitPaise: 80000);
    final budgetsOver = await catRepo.listBudgetsWithSpend(month: now);
    expect(budgetsOver.first.isExceeded100, isTrue);

    await txRepo.dispose();
    await catRepo.dispose();
    await db.close();
  });
}
