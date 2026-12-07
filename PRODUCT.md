# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Individual Indian UPI users who want fast, private daily spend awareness and monthly budget control on their Android phone without sharing financial SMS data with cloud apps.

## Product Purpose

Paisa.sh turns raw Android bank and UPI SMS alerts into structured, searchable expense records, category budgets, recurring-payment tracking, and exportable reports—completely offline on the device.

## Positioning

A zero-network-permission Android UPI expense tracker: `INTERNET` permission is intentionally absent from `AndroidManifest.xml`, all SMS parsing runs in a pure-Dart on-device isolate, and every byte of financial history stays in local SQLite until the user exports it.

## Operating Context

Used daily on Indian Android phones alongside UPI payments (GPay, PhonePe, Paytm, BHIM, bank apps). Reads inbox/incoming bank SMS via `READ_SMS` and `RECEIVE_SMS`, reconciles missed messages via WorkManager, protects sensitive amounts with optional biometric App Lock (`local_auth`) and Recents privacy masking, and exports CSV, PDF, or database backups locally.

## Capabilities and Constraints

- **100% offline Android-only**: No internet permission, no cloud sync, no analytics, no runtime font downloads.
- **On-device UPI SMS engine**: Pure-Dart multi-strategy parser (`lib/domain/parsing/`) with exclusion guard, isolate-backed backfill, and live SMS broadcast capture.
- **Core user workflows**:
  - Onboarding with SMS permission rationale, recovery flow, and batched backfill progress.
  - Dashboard with configurable spend overview, period switching, quick stats, switchable charts, and recent activity.
  - Activity / Transactions with 5 browse modes (Timeline, Category, Merchant, Bank, Calendar), search, filter sheet, and transaction detail / edit / categorization.
  - Budgets & Insights with monthly and category budgets (80%/100% alerts), automated spending insights, recurring payment detection, and merchant categorization rules.
  - Settings with Appearance Studio (adapted from glass/wallpaper controls to terminal/TUI theme, palette, and density controls), App Lock & Recents privacy, CSV/PDF export, and SQLite backup/restore.
  - Developer/diagnostic tools: SMS Parser TestBench and a UI/ASCII Component Showcase (replacing the Glass Gallery).
- **Code & architecture preservation**: Preserve Drift database schema, Riverpod providers, pure-Dart SMS parser, export/backup, and App Lock capabilities while fixing existing code issues.

## Brand Commitments

- **Product name**: Standardize on **Paisa.sh** (`> paisa.sh`) across the app UI, launcher label, ASCII banner, and exports while preserving internal Android `applicationId` (`com.abthedev.vetra`) and local DB/signing continuity.
- **Binding visual constraint (user-specified)**: Abandon the Liquid Glass look entirely and switch to a terminal ASCII art / Claude Code-style tool UI/UX across every surface, replacing glass/wallpaper Appearance Studio with terminal/TUI theme & density controls and replacing Glass Gallery with a UI/ASCII component showcase.

## Evidence on Hand

- Existing Flutter/Dart codebase in `lib/` and test suite in `test/`.
- App icon at `assets/icon/vetra_icon.png` and bundled fonts in `assets/fonts/` (`Inter`, `PlusJakartaSans`, `Outfit`, `DMSans`).
- Existing Android native SMS receiver and privacy screen channel in `android/app/src/main/kotlin/com/abthedev/vetra/MainActivity.kt`.

## Product Principles

1. **Zero-trust privacy by architecture**: Offline-first is enforced at the manifest level, not merely promised in copy.
2. **Instant daily clarity**: A user checking their phone after a UPI payment should immediately see what they spent today, this month, and how much budget remains.
3. **Inspectable truth**: Every parsed expense links to its bank sender, UPI ref, merchant rule, and confidence rather than acting like a black box.
4. **Native Android reliability**: Fast cold-start, smooth 60/120fps scrolling, accessible touch targets, and resilient handling of SMS permissions and empty states.

## Accessibility & Inclusion

- Supports Indian Rupee (`₹`) formatting with optional Lakh/Crore grouping (`indianGrouping`) and compact values.
- Supports dynamic text scaling, reduced motion (`reduceMotion`), and high-contrast legibility.
