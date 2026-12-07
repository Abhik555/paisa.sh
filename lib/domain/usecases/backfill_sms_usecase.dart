import 'dart:isolate';

import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/repositories/category_budget_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/sms_source/sms_data_source.dart';
import '../../domain/parsing/parsing.dart';

/// User-selectable SMS inbox backfill horizon.
enum BackfillRange {
  /// Last 30 days.
  last30Days,

  /// Last 90 days.
  last90Days,

  /// Current Indian financial year (Apr to Mar).
  financialYear,

  /// Entire device SMS inbox.
  allTime,
}

/// Progress snapshot emitted during batched isolate SMS backfill.
class BackfillProgress {
  /// Creates a [BackfillProgress].
  const BackfillProgress({
    required this.processed,
    required this.total,
    required this.matched,
    required this.inserted,
    this.isComplete = false,
  });

  /// Number of SMS messages scanned so far.
  final int processed;

  /// Estimated total messages in the selected range.
  final int total;

  /// Number of SMS matched as valid UPI transactions.
  final int matched;

  /// Number of new unique transactions inserted into Drift.
  final int inserted;

  /// Whether backfill finished.
  final bool isComplete;

  /// Normalized progress in `0.0..1.0`.
  double get fraction => total <= 0 ? (isComplete ? 1.0 : 0.0) : (processed / total).clamp(0.0, 1.0);
}

/// Scans the Android SMS inbox in batches of 500, parses each batch in a
/// background `Isolate.run`, and persists results idempotently.
class BackfillSmsUseCase {
  /// Creates a [BackfillSmsUseCase].
  BackfillSmsUseCase({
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

  /// Resolves the start timestamp in epoch milliseconds for [range].
  static int startTimestampForRange(
    BackfillRange range, {
    DateTime? now,
    int fyStartMonth = 4,
  }) {
    final ref = now ?? DateTime.now();
    switch (range) {
      case BackfillRange.last30Days:
        return ref.subtract(const Duration(days: 30)).millisecondsSinceEpoch;
      case BackfillRange.last90Days:
        return ref.subtract(const Duration(days: 90)).millisecondsSinceEpoch;
      case BackfillRange.financialYear:
        return DateFormatter.resolvePeriod(
          SpendingPeriod.financialYear,
          now: ref,
          fyStartMonth: fyStartMonth,
        ).start.millisecondsSinceEpoch;
      case BackfillRange.allTime:
        return 0;
    }
  }

  /// Streams [BackfillProgress] updates while processing the inbox in batches.
  Stream<BackfillProgress> execute(BackfillRange range) async* {
    final settings = settingsRepo.loadAppearance();
    final startMs = startTimestampForRange(
      range,
      fyStartMonth: settings.fyStartMonth,
    );

    final total = await smsSource.countInbox(startMs: startMs);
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
    final mergedSenderMap = customSenders.isEmpty
        ? null
        : <String, String>{
            ...SenderFilter.defaultSenderBankMap,
            ...customSenders,
          };

    var processed = 0;
    var matched = 0;
    var inserted = 0;
    var offset = 0;
    const batchSize = AppConstants.smsBackfillBatchSize;

    yield const BackfillProgress(
      processed: 0,
      total: 0,
      matched: 0,
      inserted: 0,
    );

    while (true) {
      final batch = await smsSource.queryInboxBatch(
        startMs: startMs,
        offset: offset,
        limit: batchSize,
      );
      if (batch.isEmpty) break;

      final isolateInput = batch
          .map(
            (m) => (
              sender: m.sender,
              body: m.body,
              timestampMs: m.timestampMs,
              simSlot: m.simSlot,
            ),
          )
          .toList(growable: false);

      final includeCredits = settings.includeCredits;
      final parsedBatch = await Isolate.run(() {
        final parser = UpiSmsParser(
          senderFilter: SenderFilter(customSenderBankMap: mergedSenderMap),
          customRules: parsingRules,
          includeCredits: includeCredits,
        );
        final results = <ParsedUpiTransaction>[];
        final simByHash = <String, int?>{};
        for (final msg in isolateInput) {
          final outcome = parser.parse(
            sender: msg.sender,
            body: msg.body,
            smsTimestampMs: msg.timestampMs,
          );
          if (outcome is ParsedTransactionOutcome) {
            results.add(outcome.transaction);
            if (msg.simSlot != null) {
              simByHash[outcome.transaction.dedupeHash] = msg.simSlot;
            }
          }
        }
        return (txs: results, simByHash: simByHash);
      });

      final batchInserted = await txRepo.saveParsedTransactions(
        parsedBatch.txs,
        simSlotsByHash: parsedBatch.simByHash,
      );

      processed += batch.length;
      matched += parsedBatch.txs.length;
      inserted += batchInserted;
      offset += batch.length;

      yield BackfillProgress(
        processed: processed,
        total: total > processed ? total : processed,
        matched: matched,
        inserted: inserted,
      );

      if (batch.length < batchSize) break;
    }

    // Also drain any background receiver queue entries.
    final pending = await smsSource.drainPendingSms();
    if (pending.isNotEmpty) {
      final parser = UpiSmsParser(
        senderFilter: SenderFilter(customSenderBankMap: mergedSenderMap),
        customRules: parsingRules,
        includeCredits: settings.includeCredits,
      );
      final pendingTxs = <ParsedUpiTransaction>[];
      for (final msg in pending) {
        final outcome = parser.parse(
          sender: msg.sender,
          body: msg.body,
          smsTimestampMs: msg.timestampMs,
        );
        if (outcome is ParsedTransactionOutcome) {
          pendingTxs.add(outcome.transaction);
        }
      }
      inserted += await txRepo.saveParsedTransactions(pendingTxs);
      matched += pendingTxs.length;
    }

    await settingsRepo.setLastSyncTimestampMs(
      DateTime.now().millisecondsSinceEpoch,
    );

    yield BackfillProgress(
      processed: processed,
      total: total > processed ? total : processed,
      matched: matched,
      inserted: inserted,
      isComplete: true,
    );
  }
}
