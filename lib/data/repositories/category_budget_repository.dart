import 'dart:async';

import 'package:drift/drift.dart';

import '../../domain/entities/category_entity.dart';
import '../db/app_database.dart';

/// Repository managing categories, auto-categorization rules, payee aliases,
/// budgets, and saved filter presets.
class CategoryBudgetRepository {
  /// Creates a [CategoryBudgetRepository].
  CategoryBudgetRepository(this._db);

  final AppDatabase _db;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  /// Stream emitted on category, rule, alias, or budget changes.
  Stream<void> get changes => _changesController.stream;

  void _notify() {
    if (!_changesController.isClosed) _changesController.add(null);
  }

  /// Fetches all categories sorted by `sortOrder`.
  Future<List<CategoryEntity>> listCategories() async {
    final rows = await (_db.select(_db.categories)
          ..orderBy(<OrderingTerm Function($CategoriesTable)>[
            (c) => OrderingTerm.asc(c.sortOrder),
            (c) => OrderingTerm.asc(c.id),
          ]))
        .get();
    return rows
        .map(
          (c) => CategoryEntity(
            id: c.id,
            name: c.name,
            icon: c.icon,
            color: c.color,
            isDefault: c.isDefault,
            sortOrder: c.sortOrder,
          ),
        )
        .toList(growable: false);
  }

  /// Creates or updates a category.
  Future<int> saveCategory({
    int? id,
    required String name,
    required String icon,
    required int color,
    int sortOrder = 50,
  }) async {
    final result = id == null
        ? await _db.into(_db.categories).insert(
              CategoriesCompanion.insert(
                name: name.trim(),
                icon: icon.trim(),
                color: color,
                isDefault: const Value(false),
                sortOrder: Value(sortOrder),
              ),
            )
        : await (_db.update(_db.categories)..where((c) => c.id.equals(id)))
            .write(
              CategoriesCompanion(
                name: Value(name.trim()),
                icon: Value(icon.trim()),
                color: Value(color),
                sortOrder: Value(sortOrder),
              ),
            );
    _notify();
    return result;
  }

  /// Deletes a non-default category and reassigns its transactions to `Other`.
  Future<void> deleteCustomCategory(int id) async {
    await _db.transaction(() async {
      final other = await (_db.select(_db.categories)
            ..where((c) => c.name.equals('Other')))
          .getSingleOrNull();
      if (other != null && other.id != id) {
        await (_db.update(_db.transactions)
              ..where((t) => t.categoryId.equals(id)))
            .write(TransactionsCompanion(categoryId: Value(other.id)));
      }
      await (_db.delete(_db.categories)
            ..where((c) => c.id.equals(id) & c.isDefault.equals(false)))
          .go();
    });
    _notify();
  }

  /// Lists all custom keyword/VPA categorization rules.
  Future<List<CategoryRuleEntity>> listRules() async {
    final rows = await _db.customSelect(
      '''
      SELECT r.id, r.keyword_or_vpa, r.category_id, r.priority, c.name AS cat_name
      FROM category_rules r
      INNER JOIN categories c ON c.id = r.category_id
      ORDER BY r.priority DESC, r.id DESC
      ''',
      readsFrom: <TableInfo<Table, Object?>>{_db.categoryRules, _db.categories},
    ).get();

    return rows
        .map(
          (r) => CategoryRuleEntity(
            id: r.read<int>('id'),
            keywordOrVpa: r.read<String>('keyword_or_vpa'),
            categoryId: r.read<int>('category_id'),
            categoryName: r.read<String>('cat_name'),
            priority: r.read<int>('priority'),
          ),
        )
        .toList(growable: false);
  }

  /// Inserts or updates a keyword/VPA rule.
  Future<void> saveRule({
    required String keywordOrVpa,
    required int categoryId,
    int priority = 50,
  }) async {
    await _db.into(_db.categoryRules).insertOnConflictUpdate(
          CategoryRulesCompanion.insert(
            keywordOrVpa: keywordOrVpa.trim().toLowerCase(),
            categoryId: categoryId,
            priority: Value(priority),
          ),
        );
    _notify();
  }

  /// Deletes a rule by [id].
  Future<void> deleteRule(int id) async {
    await (_db.delete(_db.categoryRules)..where((r) => r.id.equals(id))).go();
    _notify();
  }

  /// Lists all user-defined payee aliases.
  Future<List<PayeeAliasEntity>> listAliases() async {
    final rows = await _db.select(_db.payeeAliases).get();
    return rows
        .map(
          (a) => PayeeAliasEntity(
            rawName: a.rawName,
            displayName: a.displayName,
          ),
        )
        .toList(growable: false);
  }

  /// Saves a payee alias.
  Future<void> saveAlias(String rawName, String displayName) async {
    await _db.into(_db.payeeAliases).insertOnConflictUpdate(
          PayeeAliasesCompanion.insert(
            rawName: rawName,
            displayName: displayName.trim(),
          ),
        );
    _notify();
  }

  /// Deletes a payee alias.
  Future<void> deleteAlias(String rawName) async {
    await (_db.delete(_db.payeeAliases)
          ..where((a) => a.rawName.equals(rawName)))
        .go();
    _notify();
  }

  /// Lists all budgets enriched with current month spending totals via SQL.
  Future<List<BudgetEntity>> listBudgetsWithSpend({DateTime? month}) async {
    final ref = month ?? DateTime.now();
    final monthStart = DateTime(ref.year, ref.month).millisecondsSinceEpoch;
    final monthEnd =
        DateTime(ref.year, ref.month + 1, 0, 23, 59, 59, 999)
            .millisecondsSinceEpoch;

    final rows = await _db.customSelect(
      '''
      SELECT b.id, b.category_id, b.limit_paise, b.alert80_enabled, b.alert100_enabled,
             c.name AS cat_name, c.icon AS cat_icon, c.color AS cat_color,
             COALESCE((
               SELECT SUM(t.amount_paise)
               FROM transactions t
               WHERE t.is_hidden = 0
                 AND t.type = 'debit'
                 AND t.sms_timestamp BETWEEN ? AND ?
                 AND (b.category_id IS NULL OR t.category_id = b.category_id)
             ), 0) AS spent_paise
      FROM budgets b
      LEFT JOIN categories c ON c.id = b.category_id
      ORDER BY b.category_id IS NOT NULL ASC, spent_paise DESC
      ''',
      variables: <Variable<Object>>[
        Variable.withInt(monthStart),
        Variable.withInt(monthEnd),
      ],
      readsFrom: <TableInfo<Table, Object?>>{
        _db.budgets,
        _db.categories,
        _db.transactions,
      },
    ).get();

    return rows
        .map(
          (r) => BudgetEntity(
            id: r.read<int>('id'),
            categoryId: r.readNullable<int>('category_id'),
            categoryName: r.readNullable<String>('cat_name'),
            categoryIcon: r.readNullable<String>('cat_icon'),
            categoryColor: r.readNullable<int>('cat_color'),
            limitPaise: r.read<int>('limit_paise'),
            spentPaise: r.read<int>('spent_paise'),
            alert80Enabled: r.read<int>('alert80_enabled') == 1,
            alert100Enabled: r.read<int>('alert100_enabled') == 1,
          ),
        )
        .toList(growable: false);
  }

  /// Creates or updates an overall (`categoryId == null`) or category budget.
  Future<void> upsertBudget({
    int? categoryId,
    required int limitPaise,
    bool alert80Enabled = true,
    bool alert100Enabled = true,
  }) async {
    final existing = categoryId == null
        ? await (_db.select(_db.budgets)
              ..where((b) => b.categoryId.isNull()))
            .getSingleOrNull()
        : await (_db.select(_db.budgets)
              ..where((b) => b.categoryId.equals(categoryId)))
            .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.budgets).insert(
            BudgetsCompanion.insert(
              categoryId: Value(categoryId),
              limitPaise: limitPaise,
              alert80Enabled: Value(alert80Enabled),
              alert100Enabled: Value(alert100Enabled),
            ),
          );
    } else {
      await (_db.update(_db.budgets)..where((b) => b.id.equals(existing.id)))
          .write(
        BudgetsCompanion(
          limitPaise: Value(limitPaise),
          alert80Enabled: Value(alert80Enabled),
          alert100Enabled: Value(alert100Enabled),
        ),
      );
    }
    _notify();
  }

  /// Deletes a budget by [id].
  Future<void> deleteBudget(int id) async {
    await (_db.delete(_db.budgets)..where((b) => b.id.equals(id))).go();
    _notify();
  }

  /// Lists saved transaction filter presets.
  Future<List<FilterPresetEntity>> listFilterPresets() async {
    final rows = await (_db.select(_db.filterPresets)
          ..orderBy(<OrderingTerm Function($FilterPresetsTable)>[
            (p) => OrderingTerm.desc(p.createdAt),
          ]))
        .get();
    return rows
        .map(
          (p) => FilterPresetEntity(
            id: p.id,
            name: p.name,
            filterJson: p.filterJson,
            createdAt: DateTime.fromMillisecondsSinceEpoch(p.createdAt),
          ),
        )
        .toList(growable: false);
  }

  /// Saves a named transaction filter preset.
  Future<void> saveFilterPreset(String name, String filterJson) async {
    await _db.into(_db.filterPresets).insertOnConflictUpdate(
          FilterPresetsCompanion.insert(
            name: name.trim(),
            filterJson: filterJson,
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    _notify();
  }

  /// Deletes a saved filter preset.
  Future<void> deleteFilterPreset(int id) async {
    await (_db.delete(_db.filterPresets)..where((p) => p.id.equals(id))).go();
    _notify();
  }

  /// Releases stream resources.
  Future<void> dispose() => _changesController.close();
}
