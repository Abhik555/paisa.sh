import 'package:drift/drift.dart';

/// Categories table (`Food & Dining`, `Groceries`, custom categories, etc.).
class Categories extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Unique category display name.
  TextColumn get name => text().unique()();

  /// Emoji or icon identifier.
  TextColumn get icon => text()();

  /// ARGB color integer.
  IntColumn get color => integer()();

  /// Whether seeded as a built-in default category.
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  /// Sort order in pickers and lists.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Persisted UPI transactions table with SQL indexes on timestamp, category,
/// and payee for 10,000+ row performance.
@TableIndex(name: 'idx_tx_sms_timestamp', columns: {#smsTimestamp})
@TableIndex(name: 'idx_tx_category_id', columns: {#categoryId})
@TableIndex(name: 'idx_tx_payee_name', columns: {#payeeName})
@TableIndex(
  name: 'idx_tx_type_hidden_ts',
  columns: {#type, #isHidden, #smsTimestamp},
)
class Transactions extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Unique 12-digit UPI reference / RRN (nullable when SMS omits it).
  TextColumn get upiRef => text().nullable().unique()();

  /// Fallback SHA-256 hash of `(sender + body + timestamp)` for idempotency.
  TextColumn get dedupeHash => text().unique()();

  /// Transaction amount stored as integer paise (`₹500.00` = `50000`).
  IntColumn get amountPaise => integer()();

  /// Transaction type (`'debit'` or `'credit'`).
  TextColumn get type => text()();

  /// Cleaned payee/merchant name.
  TextColumn get payeeName => text()();

  /// Extracted VPA if present (`swiggy@okaxis`).
  TextColumn get payeeVpa => text().nullable()();

  /// Canonical bank or wallet name.
  TextColumn get bank => text().nullable()();

  /// Last 4 digits of account.
  TextColumn get accountLast4 => text().nullable()();

  /// Assigned category foreign key.
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Optional user note.
  TextColumn get note => text().nullable()();

  /// JSON-encoded array of user tags.
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();

  /// Original SMS sender ID (`VM-HDFCBK`).
  TextColumn get smsSender => text()();

  /// Original raw SMS text.
  TextColumn get rawBody => text()();

  /// Transaction / SMS epoch timestamp in milliseconds.
  IntColumn get smsTimestamp => integer()();

  /// Epoch timestamp when parsed.
  IntColumn get parsedAt => integer()();

  /// Whether manually created or edited by the user.
  BoolColumn get isManualOverride =>
      boolean().withDefault(const Constant(false))();

  /// Whether hidden from dashboard spending totals.
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();

  /// Optional dual-SIM subscription/slot index.
  IntColumn get simSlot => integer().nullable()();
}

/// Auto-categorization rules mapping keyword or VPA to a category.
class CategoryRules extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Lowercase keyword or VPA fragment.
  TextColumn get keywordOrVpa => text().unique()();

  /// Target category foreign key.
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.cascade)();

  /// Rule priority (higher wins).
  IntColumn get priority => integer().withDefault(const Constant(10))();
}

/// Payee alias mappings (`raw_name` -> `display_name`).
class PayeeAliases extends Table {
  /// Raw payee string or VPA (primary key).
  TextColumn get rawName => text()();

  /// User-defined friendly display name.
  TextColumn get displayName => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{rawName};
}

/// Monthly overall and per-category budgets.
class Budgets extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Null for overall monthly budget, or FK to [Categories].
  IntColumn get categoryId => integer()
      .nullable()
      .unique()
      .references(Categories, #id, onDelete: KeyAction.cascade)();

  /// Monthly budget limit in paise.
  IntColumn get limitPaise => integer()();

  /// Alert when spending reaches 80%.
  BoolColumn get alert80Enabled => boolean().withDefault(const Constant(true))();

  /// Alert when spending reaches 100%.
  BoolColumn get alert100Enabled =>
      boolean().withDefault(const Constant(true))();
}

/// Saved transaction filter presets.
class FilterPresets extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Preset name.
  TextColumn get name => text().unique()();

  /// Serialized filter JSON.
  TextColumn get filterJson => text()();

  /// Creation epoch millis.
  IntColumn get createdAt => integer()();
}

/// Key-value settings store for app/theme/backup preferences.
class Settings extends Table {
  /// Setting key.
  TextColumn get key => text()();

  /// Setting value (plain or JSON).
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
