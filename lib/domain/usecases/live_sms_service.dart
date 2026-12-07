import 'dart:async';

import 'package:workmanager/workmanager.dart';

import '../../core/constants/app_constants.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/category_budget_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/sms_source/sms_data_source.dart';
import '../parsing/parsing.dart';

/// Unique task name for periodic WorkManager background SMS reconciliation.
const String smsSyncTaskName = 'rupee_glass_periodic_sms_sync';

/// Top-level WorkManager dispatcher invoked in a background Android isolate.
@pragma('vm:entry-point')
void rupeeGlassWorkmanagerDispatcher() {
  Workmanager().executeTask((String task, Map<String, dynamic>? inputData) async {
    if (task != smsSyncTaskName) return true;
    try {
      final db = AppDatabase();
      final txRepo = TransactionRepository(db);
      final smsSource = AndroidSmsDataSource();
      final pending = await smsSource.drainPendingSms();
      if (pending.isNotEmpty) {
        final parser = UpiSmsParser();
        final txs = <ParsedUpiTransaction>[];
        for (final msg in pending) {
          final outcome = parser.parse(
            sender: msg.sender,
            body: msg.body,
            smsTimestampMs: msg.timestampMs,
          );
          if (outcome is ParsedTransactionOutcome) {
            txs.add(outcome.transaction);
          }
        }
        await txRepo.saveParsedTransactions(txs);
      }
      await txRepo.dispose();
      await db.close();
      return true;
    } catch (_) {
      return false;
    }
  });
}

/// Manages live foreground SMS capture, pending background queue draining, and
/// WorkManager periodic sync registration.
class LiveSmsService {
  /// Creates a [LiveSmsService].
  LiveSmsService({
    required this.smsSource,
    required this.txRepo,
    required this.catRepo,
    required this.settingsRepo,
  });

  /// Platform SMS source.
  final SmsDataSource smsSource;

  /// Transaction repository.
  final TransactionRepository txRepo;

  /// Category & rules repository.
  final CategoryBudgetRepository catRepo;

  /// Settings repository.
  final SettingsRepository settingsRepo;

  StreamSubscription<RawSmsMessage>? _subscription;

  /// Initializes WorkManager periodic reconciliation safely.
  static Future<void> registerBackgroundSync() async {
    try {
      await Workmanager().initialize(rupeeGlassWorkmanagerDispatcher);
      await Workmanager().registerPeriodicTask(
        smsSyncTaskName,
        smsSyncTaskName,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (_) {
      // Safe no-op in tests or environments without Play Services/WorkManager.
    }
  }

  /// Starts listening to live incoming SMS and drains any queued background SMS.
  Future<void> start() async {
    await drainPendingAndSyncRecent();
    await _subscription?.cancel();
    _subscription = smsSource.incomingSmsStream().listen((raw) async {
      await _processSingle(raw);
    });
  }

  /// Drains background receiver queue and syncs recent messages since last sync.
  Future<int> drainPendingAndSyncRecent() async {
    var totalInserted = 0;
    final pending = await smsSource.drainPendingSms();
    for (final msg in pending) {
      totalInserted += await _processSingle(msg);
    }

    // Also reconcile recent SMS since last sync in case OEM killed receiver.
    final lastSync = settingsRepo.lastSyncTimestampMs;
    if (lastSync > 0) {
      final recentBatch = await smsSource.queryInboxBatch(
        startMs: lastSync - 60000,
        limit: AppConstants.smsBackfillBatchSize,
      );
      if (recentBatch.isNotEmpty) {
        final parser = await _buildParser();
        final parsed = <ParsedUpiTransaction>[];
        for (final msg in recentBatch) {
          final outcome = parser.parse(
            sender: msg.sender,
            body: msg.body,
            smsTimestampMs: msg.timestampMs,
          );
          if (outcome is ParsedTransactionOutcome) {
            parsed.add(outcome.transaction);
          }
        }
        totalInserted += await txRepo.saveParsedTransactions(parsed);
      }
      await settingsRepo.setLastSyncTimestampMs(
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    return totalInserted;
  }

  Future<int> _processSingle(RawSmsMessage raw) async {
    final parser = await _buildParser();
    final outcome = parser.parse(
      sender: raw.sender,
      body: raw.body,
      smsTimestampMs: raw.timestampMs,
    );
    if (outcome is ParsedTransactionOutcome) {
      return txRepo.saveParsedTransactions(
        <ParsedUpiTransaction>[outcome.transaction],
        simSlotsByHash: <String, int?>{
          outcome.transaction.dedupeHash: raw.simSlot,
        },
      );
    }
    return 0;
  }

  Future<UpiSmsParser> _buildParser() async {
    final settings = settingsRepo.loadAppearance();
    final rules = await catRepo.listRules();
    final parsingRules = rules
        .map(
          (r) => ParsingCategoryRule(
            keywordOrVpa: r.keywordOrVpa,
            categoryName: r.categoryName,
            priority: r.priority,
          ),
        )
        .toList(growable: false);
    final customSenders = settingsRepo.loadCustomBankSenders();
    return UpiSmsParser(
      senderFilter: SenderFilter(
        customSenderBankMap: customSenders.isEmpty
            ? null
            : <String, String>{
                ...SenderFilter.defaultSenderBankMap,
                ...customSenders,
              },
      ),
      customRules: parsingRules,
      includeCredits: settings.includeCredits,
    );
  }

  /// Stops live SMS subscription.
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
