/// Application-wide constants for Paisa.sh.
class AppConstants {
  const AppConstants._();

  /// Display name of the app.
  static const String appName = 'Paisa.sh';

  /// Current database schema version.
  static const int dbSchemaVersion = 1;

  /// Number of SMS messages processed per backfill batch inside an isolate.
  static const int smsBackfillBatchSize = 500;

  /// Page size for lazy-loaded transaction lists.
  static const int transactionPageSize = 50;

  /// Default financial year start month (April = 4 in India).
  static const int defaultFyStartMonth = 4;

  /// Default week start day (Monday = 1).
  static const int defaultWeekStartDay = 1;

  /// Available bundled font family identifiers.
  static const List<String> bundledFonts = <String>[
    'JetBrainsMono',
    'Inter',
    'PlusJakartaSans',
    'Outfit',
    'DMSans',
  ];

  /// In-app privacy notice displayed in onboarding and settings.
  static const String privacyStatement =
      'Paisa.sh operates 100% offline on your device. '
      'It holds no internet permission, makes zero network calls, '
      'collects no analytics, and never uploads your SMS or financial data.';
}
