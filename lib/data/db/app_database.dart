import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/constants/app_constants.dart';
import 'tables.dart';
import 'transaction_dao.dart';

part 'app_database.g.dart';

/// Default Indian UPI expense categories seeded on first database creation.
class DefaultCategories {
  const DefaultCategories._();

  /// Seed entries (`name`, `icon`, `color`, `sortOrder`).
  static const List<({String name, String icon, int color, int sortOrder})>
      items = <({String name, String icon, int color, int sortOrder})>[
    (name: 'Food & Dining', icon: '🍔', color: 0xFFFF6B6B, sortOrder: 1),
    (name: 'Groceries', icon: '🛒', color: 0xFF10B981, sortOrder: 2),
    (name: 'Transport & Fuel', icon: '🚕', color: 0xFF38BDF8, sortOrder: 3),
    (name: 'Shopping', icon: '🛍️', color: 0xFFA855F7, sortOrder: 4),
    (name: 'Bills & Utilities', icon: '⚡', color: 0xFFF59E0B, sortOrder: 5),
    (name: 'Subscriptions', icon: '🔁', color: 0xFF6366F1, sortOrder: 6),
    (name: 'Entertainment', icon: '🎬', color: 0xFFEC4899, sortOrder: 7),
    (name: 'Health & Pharmacy', icon: '💊', color: 0xFF14B8A6, sortOrder: 8),
    (name: 'Travel', icon: '✈️', color: 0xFF0EA5E9, sortOrder: 9),
    (name: 'Transfers', icon: '💸', color: 0xFF4F8CFF, sortOrder: 10),
    (name: 'Other', icon: '✨', color: 0xFF94A3B8, sortOrder: 11),
  ];
}

/// Primary Drift SQLite database for Paisa.sh.
@DriftDatabase(
  tables: <Type>[
    Categories,
    Transactions,
    CategoryRules,
    PayeeAliases,
    Budgets,
    FilterPresets,
    Settings,
  ],
  daos: <Type>[TransactionDao],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the persistent on-device SQLite database.
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  /// Opens an isolated database executor (e.g., `NativeDatabase.memory()`) for tests.
  AppDatabase.forTesting(super.executor);

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'rupee_glass_db');
  }

  @override
  int get schemaVersion => AppConstants.dbSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedDefaults();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Future schema migrations go here sequentially (`if (from < 2) ...`).
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  Future<void> _seedDefaults() async {
    await batch((Batch batch) {
      batch.insertAllOnConflictUpdate(
        categories,
        DefaultCategories.items
            .map(
              (c) => CategoriesCompanion.insert(
                name: c.name,
                icon: c.icon,
                color: c.color,
                isDefault: const Value(true),
                sortOrder: Value(c.sortOrder),
              ),
            )
            .toList(),
      );
    });
  }
}
