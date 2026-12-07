import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../domain/entities/transaction_entity.dart';
import '../../domain/parsing/parsing.dart';
import '../db/app_database.dart';
import '../db/transaction_dao.dart';

/// Repository bridging the Drift database and domain/UI layers.
class TransactionRepository {
  /// Creates a [TransactionRepository].
  TransactionRepository(this._db) : _dao = _db.transactionDao;

  final AppDatabase _db;
  final TransactionDao _dao;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  /// Broadcast stream fired whenever transactions or rules mutate.
  Stream<void> get changes => _changesController.stream;

  void _notifyChanged() {
    if (!_changesController.isClosed) {
      _changesController.add(null);
    }
  }

  /// Maps category names to IDs and inserts parsed transactions idempotently.
  Future<int> saveParsedTransactions(
    List<ParsedUpiTransaction> parsed, {
    Map<String, int?> simSlotsByHash = const <String, int?>{},
    bool isManualOverride = false,
  }) async {
    if (parsed.isEmpty) return 0;

    final catRows = await _db.select(_db.categories).get();
    final catMap = <String, int>{
      for (final c in catRows) c.name.toLowerCase(): c.id,
    };
    final fallbackCatId = catMap['other'] ?? catRows.first.id;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final companions = parsed.map((tx) {
      final catId = catMap[tx.categoryName.toLowerCase()] ?? fallbackCatId;
      return TransactionsCompanion.insert(
        upiRef: Value(tx.upiRef),
        dedupeHash: tx.dedupeHash,
        amountPaise: tx.amountPaise,
        type: tx.type.name,
        payeeName: tx.payeeName,
        payeeVpa: Value(tx.payeeVpa),
        bank: Value(tx.bank),
        accountLast4: Value(tx.accountLast4),
        categoryId: catId,
        smsSender: tx.smsSender,
        rawBody: tx.rawBody,
        smsTimestamp: tx.transactionDate.millisecondsSinceEpoch,
        parsedAt: nowMs,
        isManualOverride: Value(isManualOverride),
        simSlot: Value(simSlotsByHash[tx.dedupeHash]),
      );
    }).toList(growable: false);

    final inserted = await _dao.insertBatchIdempotent(companions);
    if (inserted > 0) {
      _notifyChanged();
    }
    return inserted;
  }

  /// Queries a paginated list of transactions matching [filter].
  Future<List<TransactionEntity>> queryTransactions({
    TransactionFilter filter = const TransactionFilter(),
    int limit = 50,
    int offset = 0,
  }) {
    return _dao.queryTransactions(filter: filter, limit: limit, offset: offset);
  }

  /// Fetches a single transaction by [id].
  Future<TransactionEntity?> getById(int id) async {
    final rows = await _dao.queryTransactions(
      filter: const TransactionFilter(includeHidden: true),
      limit: 10000,
    );
    for (final tx in rows) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  /// Computes SQL-aggregated dashboard stats for `[start, end]`.
  Future<DashboardStats> fetchDashboardStats({
    required DateTime start,
    required DateTime end,
  }) {
    return _dao.fetchDashboardStats(start: start, end: end);
  }

  /// Computes SQL-aggregated category spend breakdown.
  Future<List<CategorySpend>> fetchCategoryBreakdown({
    required DateTime start,
    required DateTime end,
  }) {
    return _dao.fetchCategoryBreakdown(start: start, end: end);
  }

  /// Computes SQL-aggregated daily spend buckets.
  Future<List<DailySpendBucket>> fetchDailyBuckets({
    required DateTime start,
    required DateTime end,
  }) {
    return _dao.fetchDailyBuckets(start: start, end: end);
  }

  /// Computes SQL-aggregated hour-of-day distribution.
  Future<Map<int, int>> fetchHourDistribution({
    required DateTime start,
    required DateTime end,
  }) {
    return _dao.fetchHourDistribution(start: start, end: end);
  }

  /// Computes SQL-aggregated weekday distribution.
  Future<Map<int, int>> fetchWeekdayDistribution({
    required DateTime start,
    required DateTime end,
  }) {
    return _dao.fetchWeekdayDistribution(start: start, end: end);
  }

  /// Computes SQL-aggregated ranked merchant summaries.
  Future<List<MerchantSpendSummary>> fetchMerchantSummaries({
    DateTime? start,
    DateTime? end,
    int limit = 100,
  }) {
    return _dao.fetchMerchantSummaries(start: start, end: end, limit: limit);
  }

  /// Computes SQL-aggregated bank/account summaries.
  Future<List<AccountSpendSummary>> fetchAccountSummaries({
    DateTime? start,
    DateTime? end,
  }) {
    return _dao.fetchAccountSummaries(start: start, end: end);
  }

  /// Lists distinct banks currently stored for filter chips.
  Future<List<String>> listDistinctBanks() async {
    final rows = await (_db.selectOnly(_db.transactions, distinct: true)
          ..addColumns(<Expression<Object>>[_db.transactions.bank])
          ..where(_db.transactions.bank.isNotNull()))
        .get();
    return rows
        .map((r) => r.read(_db.transactions.bank))
        .whereType<String>()
        .toList(growable: false)
      ..sort();
  }

  /// Lists distinct account last-4 suffixes currently stored for filter chips.
  Future<List<String>> listDistinctAccounts() async {
    final rows = await (_db.selectOnly(_db.transactions, distinct: true)
          ..addColumns(<Expression<Object>>[_db.transactions.accountLast4])
          ..where(_db.transactions.accountLast4.isNotNull()))
        .get();
    return rows
        .map((r) => r.read(_db.transactions.accountLast4))
        .whereType<String>()
        .toList(growable: false)
      ..sort();
  }

  /// Updates category, note, tags, hidden state, or display alias on a transaction.
  Future<void> updateTransaction({
    required int id,
    required String rawPayeeName,
    int? categoryId,
    String? note,
    List<String>? tags,
    bool? isHidden,
    String? displayAlias,
  }) async {
    await _db.transaction(() async {
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          categoryId:
              categoryId != null ? Value(categoryId) : const Value.absent(),
          note: note != null ? Value(note) : const Value.absent(),
          tagsJson:
              tags != null ? Value(jsonEncode(tags)) : const Value.absent(),
          isHidden: isHidden != null ? Value(isHidden) : const Value.absent(),
          isManualOverride: const Value(true),
        ),
      );

      if (displayAlias != null) {
        final trimmed = displayAlias.trim();
        if (trimmed.isEmpty) {
          await (_db.delete(_db.payeeAliases)
                ..where((a) => a.rawName.equals(rawPayeeName)))
              .go();
        } else {
          await _db.into(_db.payeeAliases).insertOnConflictUpdate(
                PayeeAliasesCompanion.insert(
                  rawName: rawPayeeName,
                  displayName: trimmed,
                ),
              );
        }
      }
    });
    _notifyChanged();
  }

  /// Creates a keyword/VPA rule for [keywordOrVpa] -> [categoryId] and updates
  /// all existing matching transactions.
  Future<int> applyCategoryToAllFromPayee({
    required String keywordOrVpa,
    required int categoryId,
    int priority = 50,
  }) async {
    final needle = keywordOrVpa.trim().toLowerCase();
    if (needle.isEmpty) return 0;

    final updatedCount = await _db.transaction(() async {
      await _db.into(_db.categoryRules).insertOnConflictUpdate(
            CategoryRulesCompanion.insert(
              keywordOrVpa: needle,
              categoryId: categoryId,
              priority: Value(priority),
            ),
          );

      final count = await (_db.update(_db.transactions)
            ..where(
              (t) =>
                  t.payeeName.lower().like('%$needle%') |
                  t.payeeVpa.lower().like('%$needle%'),
            ))
          .write(TransactionsCompanion(categoryId: Value(categoryId)));
      return count;
    });

    _notifyChanged();
    return updatedCount;
  }

  /// Toggles hidden status on a transaction (used by swipe actions).
  Future<void> setHidden(int id, {required bool hidden}) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id)))
        .write(TransactionsCompanion(isHidden: Value(hidden)));
    _notifyChanged();
  }

  /// Permanently deletes a transaction by [id].
  Future<void> deleteTransaction(int id) async {
    await (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
    _notifyChanged();
  }

  /// Re-parses stored raw SMS records in a background isolate after parser updates
  /// (preserving transactions marked `isManualOverride`).
  Future<int> reparseStoredTransactions({required bool includeCredits}) async {
    final rows = await (_db.select(_db.transactions)
          ..where((t) => t.isManualOverride.equals(false)))
        .get();
    if (rows.isEmpty) return 0;

    final rules = await _db.select(_db.categoryRules).get();
    final categories = await _db.select(_db.categories).get();
    final catIdToName = <int, String>{
      for (final c in categories) c.id: c.name,
    };
    final catNameToId = <String, int>{
      for (final c in categories) c.name.toLowerCase(): c.id,
    };

    final parsingRules = rules
        .map(
          (r) => ParsingCategoryRule(
            keywordOrVpa: r.keywordOrVpa,
            categoryName: catIdToName[r.categoryId] ?? 'Other',
            priority: r.priority,
          ),
        )
        .toList(growable: false);

    final inputs = rows
        .map(
          (r) => (
            id: r.id,
            sender: r.smsSender,
            body: r.rawBody,
            timestampMs: r.smsTimestamp,
          ),
        )
        .toList(growable: false);

    final reparsed = await Isolate.run(() {
      final parser = UpiSmsParser(
        customRules: parsingRules,
        includeCredits: includeCredits,
      );
      final updates = <({int id, ParsedUpiTransaction tx})>[];
      for (final item in inputs) {
        final outcome = parser.parse(
          sender: item.sender,
          body: item.body,
          smsTimestampMs: item.timestampMs,
        );
        if (outcome is ParsedTransactionOutcome) {
          updates.add((id: item.id, tx: outcome.transaction));
        }
      }
      return updates;
    });

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      for (final u in reparsed) {
        final catId = catNameToId[u.tx.categoryName.toLowerCase()];
        await (_db.update(_db.transactions)..where((t) => t.id.equals(u.id)))
            .write(
          TransactionsCompanion(
            amountPaise: Value(u.tx.amountPaise),
            payeeName: Value(u.tx.payeeName),
            payeeVpa: Value(u.tx.payeeVpa),
            bank: Value(u.tx.bank),
            accountLast4: Value(u.tx.accountLast4),
            categoryId: catId != null ? Value(catId) : const Value.absent(),
            parsedAt: Value(nowMs),
          ),
        );
      }
    });

    _notifyChanged();
    return reparsed.length;
  }

  /// Releases stream resources.
  Future<void> dispose() => _changesController.close();
}
