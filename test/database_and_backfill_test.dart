import 'package:drift/native.dart';
import 'package:expense_tracker_glass/data/db/app_database.dart';
import 'package:expense_tracker_glass/data/repositories/category_budget_repository.dart';
import 'package:expense_tracker_glass/data/repositories/settings_repository.dart';
import 'package:expense_tracker_glass/data/repositories/transaction_repository.dart';
import 'package:expense_tracker_glass/data/sms_source/sms_data_source.dart';
import 'package:expense_tracker_glass/domain/entities/transaction_entity.dart';
import 'package:expense_tracker_glass/domain/usecases/backfill_sms_usecase.dart';
import 'package:expense_tracker_glass/domain/usecases/live_sms_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository txRepo;
  late CategoryBudgetRepository catRepo;
  late SettingsRepository settingsRepo;
  late FakeSmsDataSource smsSource;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    txRepo = TransactionRepository(db);
    catRepo = CategoryBudgetRepository(db);
    settingsRepo = SettingsRepository(prefs);
    smsSource = FakeSmsDataSource();
  });

  tearDown(() async {
    await smsSource.dispose();
    await txRepo.dispose();
    await catRepo.dispose();
    await db.close();
  });

  test('seeds default categories on first DB creation', () async {
    final categories = await catRepo.listCategories();
    expect(categories.length, DefaultCategories.items.length);
    expect(categories.any((c) => c.name == 'Food & Dining'), isTrue);
    expect(categories.any((c) => c.name == 'Groceries'), isTrue);
  });

  test('backfill is idempotent across re-scans and missing-ref SMS', () async {
    final now = DateTime.now();
    final t1 = now.subtract(const Duration(hours: 4));
    final t2 = now.subtract(const Duration(days: 1));
    final t3 = now.subtract(const Duration(days: 2));
    final d1 = DateFormat('dd-MM-yy').format(t1);
    final d2 = DateFormat('ddMMMyy').format(t2);

    smsSource = FakeSmsDataSource(
      messages: <RawSmsMessage>[
        RawSmsMessage(
          sender: 'VM-HDFCBK',
          body:
              'Rs.500.00 debited from A/c XX1234 on $d1 to VPA swiggy@okaxis (UPI Ref No 432112345678)',
          timestampMs: t1.millisecondsSinceEpoch,
        ),
        RawSmsMessage(
          sender: 'AX-SBIUPI',
          body:
              'Your A/c XX5501 debited by Rs.80 on $d2 trf to metro@okicici via UPI.',
          timestampMs: t2.millisecondsSinceEpoch,
        ),
        RawSmsMessage(
          sender: 'VM-HDFCBK',
          body: '482910 is your OTP for UPI transaction. Do not share.',
          timestampMs: t3.millisecondsSinceEpoch,
        ),
      ],
    );

    final usecase = BackfillSmsUseCase(
      smsSource: smsSource,
      txRepo: txRepo,
      catRepo: catRepo,
      settingsRepo: settingsRepo,
    );

    final run1 = await usecase.execute(BackfillRange.last30Days).toList();
    expect(run1.last.isComplete, isTrue);
    expect(run1.last.matched, 2);
    expect(run1.last.inserted, 2);

    final run2 = await usecase.execute(BackfillRange.last30Days).toList();
    expect(run2.last.inserted, 0);

    final rows = await txRepo.queryTransactions();
    expect(rows.length, 2);
  });

  test('computes SQL aggregations, rules, aliases, and live SMS capture', () async {
    final now = DateTime.now();
    final dNumeric = DateFormat('dd-MM-yy').format(now);

    final liveService = LiveSmsService(
      smsSource: smsSource,
      txRepo: txRepo,
      catRepo: catRepo,
      settingsRepo: settingsRepo,
    );
    await liveService.start();

    smsSource.emitIncoming(
      RawSmsMessage(
        sender: 'BZ-AXISBK',
        body:
            'INR 650.00 debited from A/c XX7621 on $dNumeric at UPI/P2M/612345678910/BOOKMYSHOW',
        timestampMs: now.millisecondsSinceEpoch,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final txs = await txRepo.queryTransactions();
    expect(txs.length, 1);
    expect(txs.first.amountPaise, 65000);

    final stats = await txRepo.fetchDashboardStats(
      start: now.subtract(const Duration(days: 7)),
      end: now.add(const Duration(days: 1)),
    );
    expect(stats.totalDebitPaise, 65000);
    expect(stats.transactionCount, 1);

    final cats = await catRepo.listCategories();
    final foodCat = cats.firstWhere((c) => c.name == 'Food & Dining');
    await txRepo.updateTransaction(
      id: txs.first.id,
      rawPayeeName: txs.first.payeeName,
      displayAlias: 'Cinema Night',
    );
    await txRepo.applyCategoryToAllFromPayee(
      keywordOrVpa: txs.first.payeeName,
      categoryId: foodCat.id,
    );

    final updated = await txRepo.queryTransactions(
      filter: const TransactionFilter(searchQuery: 'Cinema'),
    );
    expect(updated.length, 1);
    expect(updated.first.effectivePayeeName, 'Cinema Night');
    expect(updated.first.categoryId, foodCat.id);

    await liveService.dispose();
  });
}
