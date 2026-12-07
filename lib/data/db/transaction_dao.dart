import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/utils/date_formatter.dart';
import '../../domain/entities/transaction_entity.dart';
import 'app_database.dart';
import 'tables.dart';

part 'transaction_dao.g.dart';

/// High-performance Drift DAO for transactions and SQL-level dashboard aggregations.
@DriftAccessor(tables: <Type>[Transactions, Categories, PayeeAliases])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  /// Creates a [TransactionDao].
  TransactionDao(super.db);

  /// Inserts a batch of parsed transactions idempotently inside one SQLite
  /// transaction, skipping duplicates by `upi_ref` or `dedupe_hash`.
  Future<int> insertBatchIdempotent(
    List<TransactionsCompanion> companions,
  ) async {
    if (companions.isEmpty) return 0;

    return transaction(() async {
      // Preload existing keys for fast O(1) duplicate suppression before insert.
      final refs = companions
          .map((c) => c.upiRef.present ? c.upiRef.value : null)
          .whereType<String>()
          .toSet();
      final hashes = companions
          .map((c) => c.dedupeHash.value)
          .toSet();

      final existingRefs = <String>{};
      if (refs.isNotEmpty) {
        final rows = await (selectOnly(transactions)
              ..addColumns(<Expression<Object>>[transactions.upiRef])
              ..where(transactions.upiRef.isIn(refs)))
            .get();
        for (final r in rows) {
          final v = r.read(transactions.upiRef);
          if (v != null) existingRefs.add(v);
        }
      }

      final existingHashes = <String>{};
      if (hashes.isNotEmpty) {
        final rows = await (selectOnly(transactions)
              ..addColumns(<Expression<Object>>[transactions.dedupeHash])
              ..where(transactions.dedupeHash.isIn(hashes)))
            .get();
        for (final r in rows) {
          final v = r.read(transactions.dedupeHash);
          if (v != null) existingHashes.add(v);
        }
      }

      var inserted = 0;
      for (final item in companions) {
        final ref = item.upiRef.present ? item.upiRef.value : null;
        final hash = item.dedupeHash.value;
        if ((ref != null && existingRefs.contains(ref)) ||
            existingHashes.contains(hash)) {
          continue;
        }
        await into(transactions).insert(item, mode: InsertMode.insertOrIgnore);
        if (ref != null) existingRefs.add(ref);
        existingHashes.add(hash);
        inserted++;
      }
      return inserted;
    });
  }

  /// Queries a paginated, sorted, filtered list of [TransactionEntity].
  Future<List<TransactionEntity>> queryTransactions({
    TransactionFilter filter = const TransactionFilter(),
    int limit = 50,
    int offset = 0,
  }) async {
    final whereParts = <String>[];
    final vars = <Variable<Object>>[];

    _buildFilterSql(filter, whereParts, vars);
    final whereClause =
        whereParts.isEmpty ? '1=1' : whereParts.join(' AND ');

    final orderBy = switch (filter.sort) {
      TransactionSort.dateDesc => 't.sms_timestamp DESC',
      TransactionSort.dateAsc => 't.sms_timestamp ASC',
      TransactionSort.amountDesc => 't.amount_paise DESC, t.sms_timestamp DESC',
      TransactionSort.amountAsc => 't.amount_paise ASC, t.sms_timestamp DESC',
      TransactionSort.merchantAsc =>
        'LOWER(COALESCE(a.display_name, t.payee_name)) ASC, t.sms_timestamp DESC',
      TransactionSort.categoryAsc =>
        'LOWER(c.name) ASC, t.sms_timestamp DESC',
      TransactionSort.frequencyDesc =>
        '(SELECT COUNT(*) FROM transactions t2 WHERE t2.payee_name = t.payee_name AND t2.is_hidden = 0) DESC, t.sms_timestamp DESC',
    };

    final sql = '''
      SELECT t.*, c.name AS cat_name, c.icon AS cat_icon, c.color AS cat_color,
             a.display_name AS alias_name
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      LEFT JOIN payee_aliases a ON a.raw_name = t.payee_name
      WHERE $whereClause
      ORDER BY $orderBy
      LIMIT ? OFFSET ?
    ''';

    vars.add(Variable.withInt(limit));
    vars.add(Variable.withInt(offset));

    final rows = await customSelect(
      sql,
      variables: vars,
      readsFrom: <TableInfo<Table, Object?>>{
        transactions,
        categories,
        payeeAliases,
      },
    ).get();

    return rows.map(_mapRowToEntity).toList(growable: false);
  }

  /// Computes dashboard summary stats in SQL (`GROUP BY` / `SUM` / `COUNT` / `MAX`).
  Future<DashboardStats> fetchDashboardStats({
    required DateTime start,
    required DateTime end,
  }) async {
    final prev = DateFormatter.previousPeriod(start: start, end: end);
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    final aggRow = await customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'debit' THEN amount_paise ELSE 0 END), 0) AS total_debit,
        COALESCE(SUM(CASE WHEN type = 'credit' THEN amount_paise ELSE 0 END), 0) AS total_credit,
        COALESCE(SUM(CASE WHEN type = 'debit' THEN 1 ELSE 0 END), 0) AS debit_count,
        COALESCE(MAX(CASE WHEN type = 'debit' THEN amount_paise ELSE 0 END), 0) AS max_debit
      FROM transactions
      WHERE is_hidden = 0 AND sms_timestamp BETWEEN ? AND ?
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(startMs),
        Variable.withInt(endMs),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).getSingle();

    final prevRow = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_paise), 0) AS prev_debit
      FROM transactions
      WHERE is_hidden = 0 AND type = 'debit' AND sms_timestamp BETWEEN ? AND ?
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(prev.start.millisecondsSinceEpoch),
        Variable.withInt(prev.end.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).getSingle();

    final topCatRows = await customSelect(
      '''
      SELECT c.name AS cat_name, c.icon AS cat_icon, SUM(t.amount_paise) AS total_paise
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE t.is_hidden = 0 AND t.type = 'debit' AND t.sms_timestamp BETWEEN ? AND ?
      GROUP BY t.category_id
      ORDER BY total_paise DESC
      LIMIT 1
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(startMs),
        Variable.withInt(endMs),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions, categories},
    ).get();

    final topPayeeRows = await customSelect(
      '''
      SELECT COALESCE(a.display_name, t.payee_name) AS eff_payee,
             SUM(t.amount_paise) AS total_paise
      FROM transactions t
      LEFT JOIN payee_aliases a ON a.raw_name = t.payee_name
      WHERE t.is_hidden = 0 AND t.type = 'debit' AND t.sms_timestamp BETWEEN ? AND ?
      GROUP BY eff_payee
      ORDER BY total_paise DESC
      LIMIT 1
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(startMs),
        Variable.withInt(endMs),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions, payeeAliases},
    ).get();

    final totalDebit = aggRow.read<int>('total_debit');
    final totalCredit = aggRow.read<int>('total_credit');
    final debitCount = aggRow.read<int>('debit_count');
    final maxDebit = aggRow.read<int>('max_debit');
    final prevDebit = prevRow.read<int>('prev_debit');

    final avg = debitCount == 0 ? 0 : (totalDebit / debitCount).round();
    final spanDays = (end.difference(start).inDays + 1).clamp(1, 3660);
    final dailyAvg = (totalDebit / spanDays).round();

    final now = DateTime.now();
    final daysInCurrentMonth = DateTime(now.year, now.month + 1, 0).day;
    final elapsedMonthDays = now.day.clamp(1, daysInCurrentMonth);
    final monthStartMs = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final monthTotalRow = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_paise), 0) AS m_total
      FROM transactions
      WHERE is_hidden = 0 AND type = 'debit' AND sms_timestamp BETWEEN ? AND ?
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(monthStartMs),
        Variable.withInt(now.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).getSingle();
    final currentMonthSpent = monthTotalRow.read<int>('m_total');
    final projectedMonthEnd =
        ((currentMonthSpent / elapsedMonthDays) * daysInCurrentMonth).round();

    return DashboardStats(
      totalDebitPaise: totalDebit,
      totalCreditPaise: totalCredit,
      previousDebitPaise: prevDebit,
      transactionCount: debitCount,
      averagePaise: avg,
      highestPaise: maxDebit,
      dailyAveragePaise: dailyAvg,
      projectedMonthEndPaise: projectedMonthEnd,
      topCategoryName:
          topCatRows.isEmpty ? null : topCatRows.first.read<String>('cat_name'),
      topCategoryIcon:
          topCatRows.isEmpty ? null : topCatRows.first.read<String>('cat_icon'),
      topCategoryPaise:
          topCatRows.isEmpty ? 0 : topCatRows.first.read<int>('total_paise'),
      topPayeeName: topPayeeRows.isEmpty
          ? null
          : topPayeeRows.first.read<String>('eff_payee'),
      topPayeePaise:
          topPayeeRows.isEmpty ? 0 : topPayeeRows.first.read<int>('total_paise'),
    );
  }

  /// SQL `GROUP BY` category breakdown for donut charts and category view.
  Future<List<CategorySpend>> fetchCategoryBreakdown({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await customSelect(
      '''
      SELECT c.id AS cat_id, c.name AS cat_name, c.icon AS cat_icon,
             c.color AS cat_color,
             COALESCE(SUM(t.amount_paise), 0) AS total_paise,
             COUNT(t.id) AS tx_count
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE t.is_hidden = 0 AND t.type = 'debit' AND t.sms_timestamp BETWEEN ? AND ?
      GROUP BY c.id
      ORDER BY total_paise DESC
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(end.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions, categories},
    ).get();

    return rows
        .map(
          (r) => CategorySpend(
            categoryId: r.read<int>('cat_id'),
            name: r.read<String>('cat_name'),
            icon: r.read<String>('cat_icon'),
            color: r.read<int>('cat_color'),
            totalPaise: r.read<int>('total_paise'),
            count: r.read<int>('tx_count'),
          ),
        )
        .toList(growable: false);
  }

  /// SQL `GROUP BY` calendar day spending buckets for bar, trend, and heatmap charts.
  Future<List<DailySpendBucket>> fetchDailyBuckets({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await customSelect(
      '''
      SELECT strftime('%Y-%m-%d', sms_timestamp / 1000, 'unixepoch', 'localtime') AS day_key,
             COALESCE(SUM(amount_paise), 0) AS total_paise,
             COUNT(id) AS tx_count
      FROM transactions
      WHERE is_hidden = 0 AND type = 'debit' AND sms_timestamp BETWEEN ? AND ?
      GROUP BY day_key
      ORDER BY day_key ASC
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(end.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).get();

    return rows.map((r) {
      final parts = r.read<String>('day_key').split('-');
      final day = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      return DailySpendBucket(
        day: day,
        totalPaise: r.read<int>('total_paise'),
        count: r.read<int>('tx_count'),
      );
    }).toList(growable: false);
  }

  /// SQL `GROUP BY` hour of day (0..23) spend totals.
  Future<Map<int, int>> fetchHourDistribution({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await customSelect(
      '''
      SELECT CAST(strftime('%H', sms_timestamp / 1000, 'unixepoch', 'localtime') AS INTEGER) AS hr,
             COALESCE(SUM(amount_paise), 0) AS total_paise
      FROM transactions
      WHERE is_hidden = 0 AND type = 'debit' AND sms_timestamp BETWEEN ? AND ?
      GROUP BY hr
      ORDER BY hr ASC
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(end.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).get();

    return <int, int>{
      for (final r in rows) r.read<int>('hr'): r.read<int>('total_paise'),
    };
  }

  /// SQL `GROUP BY` weekday (0=Sun..6=Sat) spend totals.
  Future<Map<int, int>> fetchWeekdayDistribution({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await customSelect(
      '''
      SELECT CAST(strftime('%w', sms_timestamp / 1000, 'unixepoch', 'localtime') AS INTEGER) AS wd,
             COALESCE(SUM(amount_paise), 0) AS total_paise
      FROM transactions
      WHERE is_hidden = 0 AND type = 'debit' AND sms_timestamp BETWEEN ? AND ?
      GROUP BY wd
      ORDER BY wd ASC
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(end.millisecondsSinceEpoch),
      ],
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).get();

    return <int, int>{
      for (final r in rows) r.read<int>('wd'): r.read<int>('total_paise'),
    };
  }

  /// SQL `GROUP BY` ranked merchant/payee summaries.
  Future<List<MerchantSpendSummary>> fetchMerchantSummaries({
    DateTime? start,
    DateTime? end,
    int limit = 100,
  }) async {
    final where = <String>['t.is_hidden = 0', "t.type = 'debit'"];
    final vars = <Variable<Object>>[];
    if (start != null) {
      where.add('t.sms_timestamp >= ?');
      vars.add(Variable.withInt(start.millisecondsSinceEpoch));
    }
    if (end != null) {
      where.add('t.sms_timestamp <= ?');
      vars.add(Variable.withInt(end.millisecondsSinceEpoch));
    }
    vars.add(Variable.withInt(limit));

    final rows = await customSelect(
      '''
      SELECT COALESCE(a.display_name, t.payee_name) AS eff_payee,
             MAX(t.payee_vpa) AS vpa,
             COALESCE(SUM(t.amount_paise), 0) AS total_paise,
             COUNT(t.id) AS tx_count
      FROM transactions t
      LEFT JOIN payee_aliases a ON a.raw_name = t.payee_name
      WHERE ${where.join(' AND ')}
      GROUP BY eff_payee
      ORDER BY total_paise DESC
      LIMIT ?
      ''',
      variables: vars,
      readsFrom: <TableInfo<Table, Object?>>{transactions, payeeAliases},
    ).get();

    return rows
        .map(
          (r) => MerchantSpendSummary(
            payeeName: r.read<String>('eff_payee'),
            payeeVpa: r.readNullable<String>('vpa'),
            totalPaise: r.read<int>('total_paise'),
            count: r.read<int>('tx_count'),
          ),
        )
        .toList(growable: false);
  }

  /// SQL `GROUP BY` bank & account last-4 summaries.
  Future<List<AccountSpendSummary>> fetchAccountSummaries({
    DateTime? start,
    DateTime? end,
  }) async {
    final where = <String>['is_hidden = 0', "type = 'debit'"];
    final vars = <Variable<Object>>[];
    if (start != null) {
      where.add('sms_timestamp >= ?');
      vars.add(Variable.withInt(start.millisecondsSinceEpoch));
    }
    if (end != null) {
      where.add('sms_timestamp <= ?');
      vars.add(Variable.withInt(end.millisecondsSinceEpoch));
    }

    final rows = await customSelect(
      '''
      SELECT COALESCE(bank, 'Unknown Bank') AS bank_name,
             COALESCE(account_last4, '••••') AS acc_last4,
             COALESCE(SUM(amount_paise), 0) AS total_paise,
             COUNT(id) AS tx_count
      FROM transactions
      WHERE ${where.join(' AND ')}
      GROUP BY bank_name, acc_last4
      ORDER BY total_paise DESC
      ''',
      variables: vars,
      readsFrom: <TableInfo<Table, Object?>>{transactions},
    ).get();

    return rows
        .map(
          (r) => AccountSpendSummary(
            bank: r.read<String>('bank_name'),
            accountLast4: r.read<String>('acc_last4'),
            totalPaise: r.read<int>('total_paise'),
            count: r.read<int>('tx_count'),
          ),
        )
        .toList(growable: false);
  }

  void _buildFilterSql(
    TransactionFilter filter,
    List<String> whereParts,
    List<Variable<Object>> vars,
  ) {
    if (!filter.includeHidden) {
      whereParts.add('t.is_hidden = 0');
    }
    if (filter.startDate != null) {
      whereParts.add('t.sms_timestamp >= ?');
      vars.add(Variable.withInt(filter.startDate!.millisecondsSinceEpoch));
    }
    if (filter.endDate != null) {
      whereParts.add('t.sms_timestamp <= ?');
      vars.add(Variable.withInt(filter.endDate!.millisecondsSinceEpoch));
    }
    if (filter.minAmountPaise != null) {
      whereParts.add('t.amount_paise >= ?');
      vars.add(Variable.withInt(filter.minAmountPaise!));
    }
    if (filter.maxAmountPaise != null) {
      whereParts.add('t.amount_paise <= ?');
      vars.add(Variable.withInt(filter.maxAmountPaise!));
    }
    if (filter.type != null) {
      whereParts.add('t.type = ?');
      vars.add(Variable.withString(filter.type!.name));
    }
    if (filter.categoryIds.isNotEmpty) {
      final placeholders = List.filled(filter.categoryIds.length, '?').join(',');
      whereParts.add('t.category_id IN ($placeholders)');
      for (final id in filter.categoryIds) {
        vars.add(Variable.withInt(id));
      }
    }
    if (filter.banks.isNotEmpty) {
      final placeholders = List.filled(filter.banks.length, '?').join(',');
      whereParts.add('t.bank IN ($placeholders)');
      for (final b in filter.banks) {
        vars.add(Variable.withString(b));
      }
    }
    if (filter.accountsLast4.isNotEmpty) {
      final placeholders =
          List.filled(filter.accountsLast4.length, '?').join(',');
      whereParts.add('t.account_last4 IN ($placeholders)');
      for (final a in filter.accountsLast4) {
        vars.add(Variable.withString(a));
      }
    }
    if (filter.payeeQuery != null && filter.payeeQuery!.trim().isNotEmpty) {
      whereParts.add('(t.payee_name LIKE ? OR a.display_name LIKE ?)');
      final pattern = '%${filter.payeeQuery!.trim()}%';
      vars.add(Variable.withString(pattern));
      vars.add(Variable.withString(pattern));
    }
    if (filter.tag != null && filter.tag!.trim().isNotEmpty) {
      whereParts.add('t.tags_json LIKE ?');
      vars.add(Variable.withString('%"${filter.tag!.trim()}"%'));
    }
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
      whereParts.add(
        '(t.payee_name LIKE ? OR a.display_name LIKE ? OR t.payee_vpa LIKE ? OR t.note LIKE ? OR t.raw_body LIKE ? OR t.bank LIKE ?)',
      );
      final pattern = '%${filter.searchQuery!.trim()}%';
      for (var i = 0; i < 6; i++) {
        vars.add(Variable.withString(pattern));
      }
    }
  }

  TransactionEntity _mapRowToEntity(QueryRow row) {
    final tagsRaw = row.read<String>('tags_json');
    List<String> tags;
    try {
      tags = (jsonDecode(tagsRaw) as List<dynamic>)
          .whereType<String>()
          .toList(growable: false);
    } catch (_) {
      tags = const <String>[];
    }

    final typeStr = row.read<String>('type');
    return TransactionEntity(
      id: row.read<int>('id'),
      upiRef: row.readNullable<String>('upi_ref'),
      dedupeHash: row.readNullable<String>('dedupe_hash'),
      amountPaise: row.read<int>('amount_paise'),
      type: typeStr == 'credit' ? TransactionType.credit : TransactionType.debit,
      payeeName: row.read<String>('payee_name'),
      displayAlias: row.readNullable<String>('alias_name'),
      payeeVpa: row.readNullable<String>('payee_vpa'),
      bank: row.readNullable<String>('bank'),
      accountLast4: row.readNullable<String>('account_last4'),
      categoryId: row.read<int>('category_id'),
      categoryName: row.read<String>('cat_name'),
      categoryIcon: row.read<String>('cat_icon'),
      categoryColor: row.read<int>('cat_color'),
      note: row.readNullable<String>('note'),
      tags: tags,
      smsSender: row.read<String>('sms_sender'),
      rawBody: row.read<String>('raw_body'),
      smsTimestamp:
          DateTime.fromMillisecondsSinceEpoch(row.read<int>('sms_timestamp')),
      parsedAt: DateTime.fromMillisecondsSinceEpoch(row.read<int>('parsed_at')),
      isManualOverride: row.read<int>('is_manual_override') == 1,
      isHidden: row.read<int>('is_hidden') == 1,
      simSlot: row.readNullable<int>('sim_slot'),
    );
  }
}
