# Paisa.sh

An Android-only, privacy-first, 100% offline **UPI Expense Tracker** built with Flutter 3, Dart 3, Drift (SQLite), Riverpod, `fl_chart`, and a **Claude Code / Terminal ASCII TUI** design system.

## Privacy Guarantee
- **Zero network calls**: `android.permission.INTERNET` is intentionally omitted from `AndroidManifest.xml`.
- **100% on-device**: All SMS scanning, UPI parsing, SQLite storage, categorization, analytics, PDF/CSV exports, and backups happen locally on your Android device.
- **Bundled fonts**: `JetBrains Mono`, `Inter`, `Plus Jakarta Sans`, `Outfit`, and `DM Sans` are bundled in `assets/fonts/` with zero runtime font downloads.

---

## Architecture

Feature-first Clean Architecture:

```text
lib/
  core/
    constants/       # Bank sender codes, privacy statement, app constants
    errors/          # Sealed AppFailure hierarchy
    terminal/        # TerminalTheme, TerminalAscii, TerminalCard, 16 Terminal* primitives
    theme/           # AppTokens (8pt grid, tabular typography, palettes), AppTheme
    utils/           # CurrencyFormatter (paise, Lakh/Crore, compact), DateFormatter (Indian FY), AppHaptics
  data/
    db/              # Drift AppDatabase, indexed tables, migrations, SQL GROUP BY TransactionDao
    sms_source/      # SmsDataSource + AndroidSmsDataSource (Kotlin MethodChannel/EventChannel + flutter_sms_inbox)
    repositories/    # TransactionRepository, CategoryBudgetRepository, SettingsRepository, ExportBackupRepository
  domain/
    entities/        # TransactionEntity, CategoryEntity, AppearanceSettings, DashboardStats
    parsing/         # PURE DART module (zero Flutter/Android imports)
    providers/       # Riverpod 3 Notifiers & Providers
    usecases/        # BackfillSmsUseCase (Isolate.run), LiveSmsService (WorkManager), Insights & RecurringDetector
  features/
    onboarding/      # ASCII banner, permission rationale, denied/settings recovery, batched backfill progress
    dashboard/       # Boxed Read(upi_ledger) hero, ASCII sparklines, 2x2 quick stats, 6 charts, tool-tree stream
    transactions/    # 5 views (Timeline, Category, Merchant, Bank, Calendar), filter bottom sheet, search, detail
    categories/      # Monthly & category budgets (80%/100% ASCII alerts), auto-insights, recurring payments, rules
    settings/        # Terminal Studio (live preview), HSV color picker, App Lock, CSV/PDF export, DB backup/restore
    debug/           # Terminal UI Component Gallery & SMS Parser TestBench
```

---

## Adding a New Bank SMS Pattern (Parser Extension Guide)

The parser in `lib/domain/parsing/` is **pure Dart** with zero Flutter or Android dependencies:

1. **Register the DLT sender code** in `SenderFilter.defaultSenderBankMap` (`lib/domain/parsing/sender_filter.dart`):
   ```dart
   'NEWBNK': 'New Bank India',
   ```
   Also add it to `lib/core/constants/bank_codes.dart`.
2. **Create a `BankParsingStrategy` subclass** in `lib/domain/parsing/bank_strategies.dart`:
   ```dart
   class NewBankUpiStrategy extends BankParsingStrategy {
     const NewBankUpiStrategy();
     @override
     String get id => 'newbank_upi';

     @override
     StrategyCandidate? tryParse({
       required String body,
       required SenderMatchResult senderMatch,
       required ParsedTransactionType type,
       required int smsTimestampMs,
     }) {
       if (!senderMatch.normalizedCode.contains('NEWBNK')) return null;
       final amount = ParsingExtractors.extractAmountPaise(body);
       if (amount == null) return null;
       // Extract payee, VPA, accountLast4, upiRef, date using ParsingExtractors
       // and return StrategyCandidate(confidence: 0.85, ...).
     }
   }
   ```
3. **Register the strategy** in `UpiSmsParser.defaultStrategies` (`lib/domain/parsing/upi_sms_parser.dart`).
4. **Add positive and negative fixtures** in `test/upi_sms_parser_test.dart` and verify with:
   ```bash
   flutter test test/upi_sms_parser_test.dart -r expanded
   ```

---

## Terminal / TUI Theming Guide

Every primitive in `lib/core/terminal/` reads from `TerminalTheme.of(context)` (`TerminalThemeData`):
- **Built-in palettes (`TerminalPalettes`)**: `Claude Obsidian`, `Paper Ledger`, `Phosphor Matrix`, `Tokyo Slate`, `Amber CRT`, and `Mono Ink`.
- **Border geometry (`TerminalBorderStyle`)**: `roundedBox` (`8dp`), `sharpGrid` (`0dp` pure TUI), and `hairline` (`10dp`).
- **ASCII Telemetry**: Real Unicode block sparklines (`▁▂▄▃▆▅▇█`), block capacity meters (`[▓▓▓▓▓▓▓▓▓░░░░░░░]`), and tool-trace inspection trees (`├─`, `└─`, `●`).
- **Live Customization**: Open **Settings → Terminal Studio** to switch palettes, border geometry, ASCII telemetry, command chrome, custom HSV accent colors, bundled fonts, density, and drag-to-reorder dashboard widgets—plus JSON preset export/import.

---

## Building & Testing on Android

### Run Tests & Static Analysis
```bash
flutter analyze
flutter test
```

### Build Signed Release APK (v2/v3 + v3.2 Hybrid Post-Quantum)
```powershell
powershell -ExecutionPolicy Bypass -File scripts/build_release_apk.ps1
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk` (signed locally with `vetra-release.jks` root + `vetra-hybrid.jks` `EC secp384r1` & `ML-DSA-87` via Android SDK Build-Tools 37.0.0 `apksigner`, with zero Play Store or third-party dependencies).

### Test Live SMS Capture on Android Emulator
Inject real UPI SMS messages to a running emulator with:
```bash
adb emu sms send VM-HDFCBK "Rs.500.00 debited from A/c XX1234 on 28-11-26 to VPA swiggy@okaxis (UPI Ref No 432112345678)"
adb emu sms send AX-SBIUPI "Dear UPI user A/C X5678 debited by 250.0 on date 28Nov26 trf to ZEPTO Refno 432112345679"
```
Or paste any raw SMS into **Settings → SMS Parser TestBench** inside the app.
