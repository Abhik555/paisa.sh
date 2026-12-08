---
name: Paisa.sh
description: Privacy-first offline Android UPI expense tracker styled as a Claude Code Command Ledger.
colors:
  claude-terracotta: "#E07A5F"
  claude-terracotta-paper: "#C85A3F"
  phosphor-mint: "#4ADE80"
  coral-alert: "#F87171"
  amber-crt: "#FBBF24"
  tokyo-cyan: "#38BDF8"
  obsidian-canvas: "#111318"
  obsidian-surface: "#171A21"
  obsidian-well: "#1D212A"
  obsidian-border: "#2B313C"
  chalk-ink: "#E6EDF3"
  slate-muted: "#9BA3B0"
  amoled-canvas: "#000000"
  paper-canvas: "#F7F5F0"
  paper-surface: "#FFFFFF"
  paper-well: "#EFECE4"
  paper-border: "#D6D1C7"
  paper-ink: "#14171F"
  paper-muted: "#4B5563"
  paper-positive: "#15803D"
  paper-negative: "#B91C1C"
  paper-warning: "#B45309"
typography:
  display:
    fontFamily: "JetBrainsMono, monospace"
    fontSize: "36px"
    fontWeight: 700
    lineHeight: 1.12
    letterSpacing: "-0.9px"
    fontFeature: "tnum"
  display-medium:
    fontFamily: "JetBrainsMono, monospace"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.16
    letterSpacing: "-0.6px"
    fontFeature: "tnum"
  headline:
    fontFamily: "Inter, PlusJakartaSans, Outfit, DMSans, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "-0.3px"
    fontFeature: "tnum"
  title:
    fontFamily: "Inter, PlusJakartaSans, Outfit, DMSans, sans-serif"
    fontSize: "18px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "-0.2px"
  title-medium:
    fontFamily: "Inter, PlusJakartaSans, Outfit, DMSans, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.35
  body:
    fontFamily: "Inter, PlusJakartaSans, Outfit, DMSans, sans-serif"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.45
  body-medium:
    fontFamily: "Inter, PlusJakartaSans, Outfit, DMSans, sans-serif"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.42
  label:
    fontFamily: "JetBrainsMono, monospace"
    fontSize: "13px"
    fontWeight: 600
    letterSpacing: "0.2px"
    fontFeature: "tnum"
  label-small:
    fontFamily: "JetBrainsMono, monospace"
    fontSize: "11px"
    fontWeight: 500
    letterSpacing: "0.3px"
    fontFeature: "tnum"
rounded:
  sharp: "0px"
  control: "6px"
  card: "8px"
  hairline: "10px"
  max: "16px"
spacing:
  space-4: "4px"
  space-8: "8px"
  space-12: "12px"
  space-16: "16px"
  space-20: "20px"
  space-24: "24px"
  space-32: "32px"
components:
  button-primary:
    backgroundColor: "{colors.claude-terracotta}"
    textColor: "{colors.obsidian-canvas}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
    height: "48px"
  button-secondary:
    backgroundColor: "{colors.obsidian-well}"
    textColor: "{colors.chalk-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
    height: "48px"
  button-ghost:
    backgroundColor: "transparent"
    textColor: "{colors.claude-terracotta}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
    height: "48px"
  button-destructive:
    backgroundColor: "rgba(248, 113, 113, 0.14)"
    textColor: "{colors.coral-alert}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
    height: "48px"
  card-terminal:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.chalk-ink}"
    rounded: "{rounded.card}"
    padding: "16px"
  chip-slash:
    backgroundColor: "{colors.obsidian-well}"
    textColor: "{colors.slate-muted}"
    typography: "{typography.label-small}"
    rounded: "{rounded.control}"
    padding: "10px 12px"
    height: "48px"
  chip-slash-selected:
    backgroundColor: "rgba(224, 122, 95, 0.18)"
    textColor: "{colors.chalk-ink}"
  input-terminal:
    backgroundColor: "{colors.obsidian-well}"
    textColor: "{colors.chalk-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "12px"
  app-bar-terminal:
    backgroundColor: "{colors.obsidian-canvas}"
    textColor: "{colors.chalk-ink}"
    padding: "0 8px"
    height: "56px"
  nav-bar-terminal:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.slate-muted}"
    typography: "{typography.label-small}"
    height: "64px"
  progress-bar-ascii:
    backgroundColor: "{colors.obsidian-well}"
    textColor: "{colors.claude-terracotta}"
    typography: "{typography.label-small}"
    rounded: "{rounded.control}"
    padding: "8px 10px"
---

# Design System: Paisa.sh

## Overview

**Creative North Star: "The Claude Code Command Ledger"**

Paisa.sh treats every Indian UPI debit, credit, and budget cap as an inspectable local tool output rather than decorative consumer fintech chrome. Having abandoned translucent glassmorphism and blurred wallpaper backdrops, every surface is opaque, flat, and bounded by crisp `1dp` hairline borders on an `8dp` spatial grid (`AppTokens`). Command prompt markers (`> paisa.sh --month`), tool headers (`● Read(upi_ledger)`), tree-structured SMS parse traces (`├─` / `└─`), and Unicode block telemetry (`▁▂▄▃▆▅▇█`, `[▓▓▓▓▓▓░░░]`) turn personal spend tracking into fast, verifiable terminal inspection.

The system adapts cleanly across six built-in terminal themes (`Claude Obsidian` default dark, `Paper Ledger` warm daylight, `Phosphor Matrix`, `Tokyo Slate`, `Amber CRT`, and `Mono Ink`) plus an optional `#000000` AMOLED mode and `highContrast` accessibility boost. All fonts—`JetBrainsMono` alongside four human-readable UI sans faces (`Inter`, `PlusJakartaSans`, `Outfit`, `DMSans`)—are bundled offline to honor Paisa.sh's zero-network-permission architecture. Confirmed visual rejections include frosted glass `BackdropFilter` overlays, ambient card drop shadows, and emoji-as-UI-icon chrome.

**Key Characteristics:**
- Opaque `1dp` hairline-framed terminal surfaces with zero ambient drop shadows.
- Monospace tabular numerics (`JetBrainsMono`, `FontFeature.tabularFigures()`) for every rupee figure, delta tag, and ASCII chart.
- Toggleable Claude Code prompt chrome (`> `, `● Tool(arg)`, `⎿ `) and Unicode block meters.
- Six curated terminal palettes (`Claude Obsidian` default dark + `Paper Ledger` warm paper light) with user-configurable corner geometry (`0dp` sharp grid to `16dp` soft box).
- 100% offline bundled typography and Android-native `48dp` interactive targets for primary actions and list rows.

## Colors

A disciplined high-contrast terminal palette anchored by deep obsidian slate (or warm archival paper in daylight mode), warm terracotta action accents, and unmistakable phosphor/coral/amber financial semantics.

### Primary
- **Claude Terracotta** (`claude-terracotta`): Primary interactive accent in dark terminal themes—drives primary filled buttons, active navigation tabs, focused input borders, highlighted ledger cards, and ASCII sparkline bars.
- **Claude Terracotta Paper** (`claude-terracotta-paper`): Deepened terracotta tuned for `Paper Ledger` daylight contrast against warm paper surfaces.

### Secondary
- **Phosphor Mint** (`phosphor-mint` / `paper-positive`): Exclusively encodes positive financial signals—incoming UPI credits (`+₹`), healthy budget progress under 80%, the `[● LOCAL]` offline verification badge, and active transaction stream dots.
- **Coral Alert** (`coral-alert` / `paper-negative`): Reserved for negative spend deltas, exceeded (`>= 100%`) budget thresholds, and destructive action buttons or swipe-to-hide affordances.

### Tertiary
- **Amber CRT** (`amber-crt` / `paper-warning`): Signals cautionary `80%–99%` budget consumption and warning status indicators.
- **Tokyo Cyan** (`tokyo-cyan`): Secondary analytical accent used in multi-series chart palettes (`Claude`, `Tokyo`) and the `Tokyo Slate` theme preset.

### Neutral
- **Obsidian Canvas** (`obsidian-canvas` / `amoled-canvas`): Primary scaffold backdrop (`#111318`, or pure `#000000` when AMOLED mode is active).
- **Obsidian Surface** (`obsidian-surface`): Elevated opaque card, modal dialog, bottom sheet, and bottom navigation container fill.
- **Obsidian Well** (`obsidian-well`): Recessed prompt well holding ASCII sparklines, `TerminalTreeOutput` parse traces, `TerminalProgressBar` tracks, secondary buttons, and text fields.
- **Obsidian Border** (`obsidian-border`): Crisp `1dp` structural hairline separating canvas, cards, inputs, and app/nav bars (`#2B313C` across both `TerminalPalettes.claudeObsidian` and `AppTheme.build`, with `#0A0B0E` elevated surfaces in AMOLED mode).
- **Chalk Ink & Slate Muted** (`chalk-ink`, `slate-muted`): Primary ink for headings and rupee totals; muted ink for metadata, bank suffixes, and tree labels (boosted to 85% foreground opacity when `highContrast` is enabled).
- **Paper Ledger Set** (`paper-canvas`, `paper-surface`, `paper-well`, `paper-border`, `paper-ink`, `paper-muted`): Warm off-white daylight terminal equivalents preventing harsh pure-white glare.

### Named Rules
**The Semantic Color Discipline Rule.** Green (`phosphor-mint`) means credits, local offline status, or healthy budget headroom; red (`coral-alert`) means exceeded caps or destructive actions; amber (`amber-crt`) means `>= 80%` budget warning. Never repurpose these semantic states as decorative card backgrounds.
**The Hairline Boundary Rule.** Surface separation comes from deliberate background steps (`canvas` -> `surface` -> `well`) paired with a `1dp` border (`obsidian-border` / `paper-border`), never translucent fills or blurred backdrops.

## Typography

**Display & Mono Font:** `JetBrainsMono` (bundled weights `400`, `500`, `600`, `700`)
**Body / UI Font:** `Inter` default (user-switchable across bundled `Inter`, `PlusJakartaSans`, `Outfit`, and `DMSans`)

**Character:** Precision monospace telemetry paired with a clean geometric sans-serif keeps command headers, rupee amounts, and SMS parse traces laser-aligned while keeping merchant names and settings descriptions effortless to scan on small Android viewports.

### Hierarchy
- **Display** (`display`: `JetBrainsMono` `700`, `36px`, `1.12` line-height, `-0.9px` tracking, `tnum`): Hero rupee totals and primary onboarding numerals (`HeroSpendCard` also splits paise fractions at `20px` muted `600` beside `32px` whole rupees).
- **Display Medium** (`display-medium`: `JetBrainsMono` `700`, `28px`, `1.16` line-height, `-0.6px` tracking, `tnum`): Secondary hero balances and onboarding headlines.
- **Headline** (`headline`: UI sans `600`, `22px`, `1.25` line-height, `-0.3px` tracking, `tnum`): Major section headings.
- **Title** (`title`: UI sans `600`, `18px`, `1.3` line-height, `-0.2px` tracking; `title-medium`: `15px`, `1.35` line-height): Modal sheet/dialog headers (`TerminalDialog`, `TerminalBottomSheet`) and transaction merchant titles (`TerminalListTile`, dropping to `14px` in `ListDensity.compact`).
- **Body** (`body`: UI sans `400`, `15px`, `1.45` line-height; `body-medium`: `13px`, `1.42` line-height): Explanatory copy, dialog messages, and muted descriptions.
- **Label** (`label`: `JetBrainsMono` `600`, `13px`, `0.2px` tracking, `tnum`; `label-small`: `11px`, `500`, `0.3px` tracking, `tnum`): Command buttons, slash chips, tool-call headers (`● Read(...)`), ASCII tree trace lines, and bottom navigation `/command` labels.

### Named Rules
**The Tabular Rupee Rule.** Every monetary amount, percentage, date stamp, and axis readout uses `JetBrainsMono` with `FontFeature.tabularFigures()` (`tnum`) so rolling counters and transaction columns never jitter horizontally.

## Layout

Paisa.sh structures screens on an `8dp` spatial grid (`space-4`, `space-8`, `space-12`, `space-16`, `space-20`, `space-24`, `space-32`). Screen scrolls use `16dp` horizontal padding (`space-16`), `12dp` top and inter-card vertical rhythm (`space-12`), and `24dp` bottom clearance (`space-24`). Compact `2x2` metric grids (`QuickStatsGrid`) replace wide horizontal card carousels so critical metrics remain visible without off-screen scrolling.

Two responsive layout classes govern shell navigation in `lib/app.dart`:
- **Compact (`< 600dp` width):** Top `TerminalAppBar` (`56dp` height + top safe area) paired with a 4-destination Material 3 Expressive floating `TerminalNavBar` (`64dp` pill container + bottom safe area) showing `Home`, `Activity`, `Budgets`, and `Settings`.
- **Expanded (`>= 600dp` width):** Replaces the bottom bar with a left-docked `TerminalNavRail` bordered by a `1dp` right hairline alongside the expanded branch viewport.

User-controlled `ListDensity` toggles vertical row padding inside `TerminalListTile` between `comfortable` (`12dp` vertical) and `compact` (`8dp` vertical), while global `MediaQuery.textScaler` honors user scale multipliers from `0.85` to `1.25`.

### Named Rules
**The 8pt Grid & 48dp Target Rule.** Layout spacing snaps to `4dp`/`8dp` multiples, and every primary interactive control (`TerminalButton`, `TerminalChip`, `TerminalSegmentedControl`, `TerminalListTile`, `IconButton`) enforces a `48dp` minimum height (`AppTokens.minTouchTarget`).

## Elevation & Depth

Paisa.sh is a **flat, shadow-free system**. Depth is communicated strictly through opaque surface value shifts (`canvas` -> `surface` -> `surfaceAlt` recessed wells) and crisp `1dp` hairline borders (`borderColor`), paired with `1px` top or bottom borders on navigation bars and modal sheets.

When a card requires active focus (`TerminalCard(highlighted: true)`), its perimeter stroke shifts to `accentColor` at `72%` opacity rather than adding elevation shadows or glow blurs. State transitions use crisp `160ms` easing (`AppTokens.fastDuration`), `190ms` branch cross-fades, `220ms` staggered `TerminalEntrance` slides (`Curves.easeOutCubic`), and a snappy spring (`mass: 1.0, stiffness: 460.0, damping: 32.0`)—all bypassed immediately (`Duration.zero`) when `reduceMotion` is enabled.

### Named Rules
**The Zero-Shadow Rule.** Cards, sheets, dialogs, and navigation chrome never cast ambient `BoxShadow` elevation. Hierarchy relies on tonal surface stepping and `1dp` perimeter hairlines.

## Shapes

Paisa.sh expresses a **bounded box-drawing geometry** echoing TUI frames (`╭─╮` and `┌─┐`), governed by two coordinated radius tiers:
- **Container Radius (`effectiveRadius`):** Defaults to gently boxed `8dp` (`roundedBox`, `card`), expanding to `10dp` in `hairline` presets or collapsing cleanly to `0dp` (`sharpGrid`) across cards, dialogs, and bottom sheets (user-adjustable `0dp–16dp` in Terminal Studio).
- **Control Radius (`controlRadius`):** Tighter `6dp` (`control`) on buttons, slash chips, text fields, recessed wells, progress bars, and `CategoryBadge` tiles—likewise snapping to `0dp` whenever `TerminalBorderStyle.sharpGrid` is active.

Every bordered container clips cleanly (`Clip.antiAlias`) with a uniform `1dp` stroke (expanding to `1.5dp` in `accentColor` only on focused `TerminalTextField` inputs).

### Named Rules
**The Sharp-Grid Cascade Rule.** Selecting `TerminalBorderStyle.sharpGrid` collapses both `effectiveRadius` and `controlRadius` to `0dp` simultaneously so inner wells and chips never clash with crisp `90°` card corners.

## Components

Every `Terminal*` primitive is opaque, `1dp`-bordered, and wired to `TerminalTheme.of(context)`.

### Buttons
- **Shape:** Compact tool corners (`6dp` `controlRadius`, `0dp` in `sharpGrid`), minimum height `48dp`.
- **Primary:** Solid `claude-terracotta` fill, high-contrast `obsidian-canvas` (`>= 4.5:1` luminance-checked `onAccentColor` where `luminance > 0.179`) bold monospace `13px` label, `12px 16px` padding, light haptic on tap.
- **Secondary / Ghost / Destructive:** Secondary uses `obsidian-well` fill with `1dp` `obsidian-border` and `chalk-ink` text; Ghost is transparent with `claude-terracotta` text; Destructive uses `coral-alert` at `14%` fill and `55%` border with `coral-alert` text.
- **Hover / Focus / Disabled:** Material `InkRipple` feedback on tap; disabled or loading states drop background to `45%` opacity, border to `60%`, and replace the leading icon with a `15dp` circular spinner.

### Chips
- **Style:** Slash/detent filter pills (`TerminalChip`) with `6dp` corners (`0dp` in `sharpGrid`), `10px 12px` padding, `48dp` minimum height (`AppTokens.minTouchTarget`), and `11–12px` monospace labels (optionally prefixed with `[*] ` / `[ ] ` detent markers).
- **State:** Unselected uses `obsidian-well` fill, `obsidian-border` stroke, and `slate-muted` text; Selected shifts to `18%` dark (`14%` light) accent fill, full `accentColor` border, bold `chalk-ink` text, and selection haptics.

### Cards / Containers
- **Corner Style:** `8dp` default (`0dp–16dp` configurable via `effectiveRadius`).
- **Background:** `obsidian-surface` (`paper-surface` in light mode); nested telemetry wells (`TerminalTreeOutput`, `TerminalProgressBar`, and `HeroSpendCard` sparkline tracks) step down tonally to `obsidian-well` without inner `1dp` borders to prevent double-bordered nesting.
- **Shadow Strategy:** None (`elevation: 0`), `1dp` `obsidian-border` stroke (`72%` `accentColor` when `highlighted: true`).
- **Internal Padding:** `16dp` default (`12dp` in dense `QuickStatsGrid` cells).

### Inputs / Fields
- **Style:** `TerminalTextField` uses `obsidian-well` fill, `6dp` corners, `12px` padding, `13.5px` monospace input text, full-contrast `slate-muted` placeholder text, and optional bold accent command prefix (`>` or `₹`).
- **Focus:** `1dp` `obsidian-border` shifts to `1.5dp` `accentColor` stroke on focus; cursor uses `accentColor`.

### Navigation
- **Top Bar (`TerminalAppBar`):** `56dp` height on `obsidian-canvas` with `1dp` bottom border, `16px` bold monospace `> paisa.sh` prompt prefix, muted `--flag` args, `[● LOCAL]` phosphor-mint status pill, and `48dp` icon actions.
- **Bottom Bar / Side Rail (`TerminalNavBar` / `TerminalNavRail`):** `60dp` full-margin (`16dp` side inset) floating Material 3 Expressive (`m3e_core`) `StadiumBorder` pill (`M3EHorizontalFloatingToolbar` + `M3EToggleButtonGroup` with `neighborSquish`, `< 600dp`) over a bottom `LinearGradient` canvas fade, or docked left `NavigationRail` (`>= 600dp`), framed with a crisp `1dp` `borderColor` hairline and `0dp` shadow elevation. Unselected tabs sit directly on the deep pill container as transparent `48dp` circular icon targets (`24dp` radius); the active tab expands into a `16%` accent-tinted capsule (`24dp` radius) with a `1dp` `accentColor` hairline border, `accentColor` icon, and bold `12px` `JetBrainsMono` label (`Home`, `Activity`, `Budgets`, `Settings`) while honoring `reduceMotion` and `highContrast`.

### Signature Components
- **Tool Header & Parse Tree (`TerminalToolHeader` + `TerminalTreeOutput`):** Claude Code `● Tool(arg)` header paired with a flat, borderless `obsidian-well` box rendering `├─` and `└─` monospace trace lines (`UPI Ref`, `Bank SMS`, `Rule Match`, `Confidence`).
- **Hero Ledger & ASCII Block Telemetry (`HeroSpendCard` + `TerminalProgressBar` + `TerminalAscii.sparkline`):** Integrates rolling tabular rupees, `▁▂▄▃▆▅▇█` daily sparkline well, and `[▓▓▓▓▓▓▓▓▓░░░░░░░]` monthly budget cap bar (`SPENT` / `CAP` footer) in flat tonal wells with automatic `accent` -> `amber-crt` (`>= 80%`) -> `coral-alert` (`>= 100%` with `!`) semantic shifts.
- **Category Badge (`CategoryBadge`):** `40dp` square `6dp`-rounded tinted container (`14%` fill, `55%` `1dp` border) mapping category names strictly to crisp Material outlined vector icons rather than emoji glyphs.

## Do's and Don'ts

### Do:
- **Do** frame all panels, sheets, dialogs, and navigation bars with opaque surfaces and `1dp` hairline borders (`obsidian-border` or `paper-border`).
- **Do** render all currency values, counts, percentages, and timestamps in `JetBrainsMono` with `tabularFigures` (`tnum`) enabled.
- **Do** honor `TerminalThemeData.reduceMotion`, `highContrast`, `showPromptChrome`, `asciiChartsEnabled`, and `borderStyle` across every custom widget.
- **Do** map financial status (`+₹` credit, `LOCAL` badge, `>= 80%` warning, `>= 100%` over-cap) strictly to `phosphor-mint`, `amber-crt`, and `coral-alert`.

### Don't:
- **Don't** reintroduce frosted glass (`BackdropFilter`), translucent surface blurs, or ambient `BoxShadow` elevation on cards or navigation chrome.
- **Don't** use emojis or Unicode pictographs as category/UI icons (`CategoryBadge` enforces Material vector outlines).
- **Don't** reference network-loaded fonts or external CDN assets; use only bundled `JetBrainsMono`, `Inter`, `PlusJakartaSans`, `Outfit`, and `DMSans`.
- **Don't** drop interactive buttons, chips, segmented controls, or list rows below `48dp` touch height (`AppTokens.minTouchTarget`).
