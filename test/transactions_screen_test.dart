import 'package:drift/native.dart';
import 'package:expense_tracker_glass/core/terminal/terminal.dart';
import 'package:expense_tracker_glass/data/db/app_database.dart';
import 'package:expense_tracker_glass/data/repositories/category_budget_repository.dart';
import 'package:expense_tracker_glass/data/repositories/settings_repository.dart';
import 'package:expense_tracker_glass/data/repositories/transaction_repository.dart';
import 'package:expense_tracker_glass/data/sms_source/sms_data_source.dart';
import 'package:expense_tracker_glass/domain/providers/app_providers.dart';
import 'package:expense_tracker_glass/domain/usecases/backfill_sms_usecase.dart';
import 'package:expense_tracker_glass/features/transactions/transactions_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('TransactionsScreen supports views, search, and detail callback', (
    tester,
  ) async {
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
      final settingsRepo = SettingsRepository(prefs);

      final now = DateTime.now();
      final dNumeric = DateFormat('dd-MM-yy').format(now);

      smsSource = FakeSmsDataSource(
        messages: <RawSmsMessage>[
          RawSmsMessage(
            sender: 'VM-HDFCBK',
            body:
                'Rs.500.00 debited from A/c XX1234 on $dNumeric to VPA swiggy@okaxis (UPI Ref No 432112345678)',
            timestampMs: now.millisecondsSinceEpoch,
          ),
          RawSmsMessage(
            sender: 'BZ-AXISBK',
            body:
                'INR 220.00 debited from A/c XX7621 on $dNumeric at UPI/P2M/612345678910/BOOKMYSHOW',
            timestampMs:
                now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
          ),
        ],
      );

      final backfill = BackfillSmsUseCase(
        smsSource: smsSource,
        txRepo: txRepo,
        catRepo: catRepo,
        settingsRepo: settingsRepo,
      );
      await backfill.execute(BackfillRange.last30Days).toList();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          smsDataSourceProvider.overrideWithValue(smsSource),
          transactionRepositoryProvider.overrideWithValue(txRepo),
          categoryBudgetRepositoryProvider.overrideWithValue(catRepo),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: TerminalTheme(
            data: TerminalThemeData.fromSpec(TerminalPalettes.claudeObsidian),
            child: TransactionsScreen(
              onOpenDetail: (_) {},
              onOpenSmsDebug: () {},
            ),
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('Bookmyshow'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'BOOKMYSHOW');
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    expect(find.text('Bookmyshow'), findsOneWidget);
    expect(find.text('Swiggy'), findsNothing);

    await tester.tap(find.text('Merchants'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('#1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await smsSource.dispose();
      await txRepo.dispose();
      await catRepo.dispose();
      await db.close();
    });
  });
}
