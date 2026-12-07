import 'package:drift/native.dart';
import 'package:expense_tracker_glass/app.dart';
import 'package:expense_tracker_glass/core/terminal/terminal.dart';
import 'package:expense_tracker_glass/data/db/app_database.dart';
import 'package:expense_tracker_glass/data/repositories/category_budget_repository.dart';
import 'package:expense_tracker_glass/data/repositories/settings_repository.dart';
import 'package:expense_tracker_glass/data/repositories/transaction_repository.dart';
import 'package:expense_tracker_glass/data/sms_source/sms_data_source.dart';
import 'package:expense_tracker_glass/domain/entities/appearance_settings.dart';
import 'package:expense_tracker_glass/domain/parsing/parsing.dart';
import 'package:expense_tracker_glass/domain/providers/app_providers.dart';
import 'package:expense_tracker_glass/domain/usecases/backfill_sms_usecase.dart';
import 'package:expense_tracker_glass/features/onboarding/onboarding_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Full end-to-end flow: Onboarding SMS permission -> Backfill -> Dashboard',
    (tester) async {
      late SharedPreferences prefs;
      late AppDatabase db;
      late TransactionRepository txRepo;
      late CategoryBudgetRepository catRepo;
      late FakeSmsDataSource smsSource;

      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        prefs = await SharedPreferences.getInstance();
        db = AppDatabase.forTesting(NativeDatabase.memory());
        txRepo = TransactionRepository(db);
        catRepo = CategoryBudgetRepository(db);

        final now = DateTime.now();
        final dNumeric = DateFormat('dd-MM-yy').format(now);
        final dAlpha = DateFormat('ddMMMyy').format(now);

        smsSource = FakeSmsDataSource(
          messages: <RawSmsMessage>[
            RawSmsMessage(
              sender: 'VM-HDFCBK',
              body:
                  'Rs.500.00 debited from A/c XX1234 on $dNumeric to VPA swiggy@okaxis (UPI Ref No 432112345678)',
              timestampMs: now.millisecondsSinceEpoch,
            ),
            RawSmsMessage(
              sender: 'AX-SBIUPI',
              body:
                  'Dear UPI user A/C X5678 debited by 150.0 on date $dAlpha trf to RAMESH KUMAR Refno 432112345679',
              timestampMs:
                  now.subtract(const Duration(hours: 3)).millisecondsSinceEpoch,
            ),
            RawSmsMessage(
              sender: 'VM-HDFCBK',
              body: '123456 is your OTP for UPI transaction. Do not share.',
              timestampMs:
                  now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch,
            ),
          ],
        );
      });

      var finished = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            smsDataSourceProvider.overrideWithValue(smsSource),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            categoryBudgetRepositoryProvider.overrideWithValue(catRepo),
          ],
          child: const PaisaShApp(
            initialRouteOverride: '/onboarding',
          ),
        ),
      );

      expect(find.text('Welcome to Paisa.sh'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            smsDataSourceProvider.overrideWithValue(smsSource),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            categoryBudgetRepositoryProvider.overrideWithValue(catRepo),
          ],
          child: TerminalTheme(
            data: TerminalThemeData.fromSpec(TerminalPalettes.claudeObsidian),
            child: MaterialApp(
              home: OnboardingScreen(
                permissionRequester: () async => PermissionStatus.granted,
                onFinished: () => finished = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pump();

      await tester.runAsync(() async {
        final backfill = BackfillSmsUseCase(
          smsSource: smsSource,
          txRepo: txRepo,
          catRepo: catRepo,
          settingsRepo: SettingsRepository(prefs),
        );
        final list = await backfill.execute(BackfillRange.last30Days).toList();
        expect(list.last.inserted, 2);
      });

      await SettingsRepository(prefs).saveAppearance(
        const AppearanceSettings(onboardingCompleted: true),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            smsDataSourceProvider.overrideWithValue(smsSource),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            categoryBudgetRepositoryProvider.overrideWithValue(catRepo),
          ],
          child: const PaisaShApp(initialRouteOverride: '/home'),
        ),
      );

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      });
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }

      expect(find.text('₹650.00', findRichText: true), findsOneWidget);
      expect(finished, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await smsSource.dispose();
        await txRepo.dispose();
        await catRepo.dispose();
        await db.close();
      });
    },
  );

  test('SQLite aggregation performance benchmark on 10,000+ transactions', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final txRepo = TransactionRepository(db);
    final now = DateTime.now();

    final batch = List<ParsedUpiTransaction>.generate(10000, (i) {
      final dt = now.subtract(Duration(minutes: i * 15));
      return ParsedUpiTransaction(
        amountPaise: 5000 + (i % 500) * 100,
        type: ParsedTransactionType.debit,
        payeeName: 'Merchant ${i % 40}',
        payeeVpa: 'merchant${i % 40}@okaxis',
        bank: 'HDFC Bank',
        accountLast4: '1234',
        upiRef: '4321${i.toString().padLeft(8, '0')}',
        dedupeHash: 'bench_$i',
        categoryName: i % 2 == 0 ? 'Food & Dining' : 'Groceries',
        smsSender: 'VM-HDFCBK',
        rawBody: 'Bench SMS $i',
        smsTimestampMs: dt.millisecondsSinceEpoch,
        transactionDate: dt,
        confidence: 0.9,
        strategyId: 'bench',
      );
    });

    await txRepo.saveParsedTransactions(batch);

    final sw = Stopwatch()..start();
    final stats = await txRepo.fetchDashboardStats(
      start: now.subtract(const Duration(days: 120)),
      end: now,
    );
    final cats = await txRepo.fetchCategoryBreakdown(
      start: now.subtract(const Duration(days: 120)),
      end: now,
    );
    final page = await txRepo.queryTransactions(limit: 50);
    sw.stop();

    expect(stats.transactionCount, 10000);
    expect(cats.length, 2);
    expect(page.length, 50);
    expect(sw.elapsedMilliseconds, lessThan(2500));

    await txRepo.dispose();
    await db.close();
  });
}
