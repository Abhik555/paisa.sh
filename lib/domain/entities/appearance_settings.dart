import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/terminal/terminal.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_formatter.dart';

/// Switchable chart visualization modes on the Dashboard.
enum DashboardChartType {
  /// Daily/weekly/monthly bar chart.
  bar,

  /// Category share donut chart.
  donut,

  /// Cumulative or daily spending trend line.
  trendLine,

  /// Calendar spend heatmap.
  heatmap,

  /// Hour-of-day distribution chart.
  hourOfDay,

  /// Weekday comparison bar chart.
  weekday,
}

/// Configurable home-screen dashboard sections (reorderable and toggleable).
enum DashboardWidgetId {
  /// Hero spend ledger card with ASCII sparkline and delta.
  heroCard,

  /// Quick stats metrics grid.
  quickStats,

  /// Switchable interactive analytics chart.
  chartCard,

  /// Budget & auto-insights summary strip.
  budgetsAndInsights,

  /// Recent swipeable transactions list.
  recentTransactions,
}

/// Transaction list grouping view modes.
enum TransactionViewMode {
  /// Day-grouped chronological timeline.
  timeline,

  /// Grouped by category totals.
  category,

  /// Ranked by merchant/payee spend.
  merchant,

  /// Grouped by bank and account suffix.
  account,

  /// Calendar month spend view.
  calendar,
}

/// List vertical row density.
enum ListDensity {
  /// Standard spacious padding.
  comfortable,

  /// High-density compact rows.
  compact,
}

/// Complete persisted terminal customization, layout, currency, and privacy settings.
@immutable
class AppearanceSettings {
  /// Creates an [AppearanceSettings].
  const AppearanceSettings({
    this.themeMode = AppThemeMode.dark,
    this.accentColorValue = 0xFFE07A5F,
    this.useDynamicColor = false,
    this.terminalPaletteId = 'claude_obsidian',
    this.borderStyle = TerminalBorderStyle.roundedBox,
    this.asciiChartsEnabled = true,
    this.showPromptChrome = true,
    this.fontFamily = 'Inter',
    this.textScale = 1.0,
    this.cardRadius = AppTokens.defaultCardRadius,
    this.listDensity = ListDensity.comfortable,
    this.homeWidgetOrder = DashboardWidgetId.values,
    this.hiddenHomeWidgets = const <DashboardWidgetId>{},
    this.defaultChartType = DashboardChartType.bar,
    this.chartPaletteName = 'Claude',
    this.animateCharts = true,
    this.indianGrouping = true,
    this.compactCurrency = false,
    this.weekStartDay = DateTime.monday,
    this.fyStartMonth = 4,
    this.defaultPeriod = SpendingPeriod.month,
    this.reduceMotion = false,
    this.highContrast = false,
    this.includeCredits = false,
    this.appLockEnabled = false,
    this.biometricLockEnabled = false,
    this.hideAmountsByDefault = false,
    this.privacyRecentsBlur = true,
    this.onboardingCompleted = false,
  });

  /// Theme brightness mode.
  final AppThemeMode themeMode;

  /// Primary accent ARGB value.
  final int accentColorValue;

  /// Whether Android 12+ Material You dynamic accent color is preferred.
  final bool useDynamicColor;

  /// Selected terminal palette ID (`claude_obsidian`, `paper_ledger`, etc.).
  final String terminalPaletteId;

  /// Border geometry style (`roundedBox`, `sharpGrid`, `hairline`).
  final TerminalBorderStyle borderStyle;

  /// Enables ASCII sparklines & block progress bars (`▁▂▃▄`, `▓▓▓░░░`).
  final bool asciiChartsEnabled;

  /// Enables Claude Code `> paisa.sh` / `● Read()` / `/tab` prefixes.
  final bool showPromptChrome;

  /// Active bundled UI font family.
  final String fontFamily;

  /// User text scale multiplier (`0.85..1.25`).
  final double textScale;

  /// Card corner radius (`0..16`).
  final double cardRadius;

  /// Comfortable vs compact row density.
  final ListDensity listDensity;

  /// Ordered home dashboard widgets.
  final List<DashboardWidgetId> homeWidgetOrder;

  /// Hidden home dashboard widgets.
  final Set<DashboardWidgetId> hiddenHomeWidgets;

  /// Default chart selected on dashboard.
  final DashboardChartType defaultChartType;

  /// Selected chart color palette name.
  final String chartPaletteName;

  /// Whether chart entry transitions animate.
  final bool animateCharts;

  /// Use Indian Lakh/Crore digit grouping (`1,23,456`).
  final bool indianGrouping;

  /// Display compact currency (`₹1.2L`, `₹3.4Cr`).
  final bool compactCurrency;

  /// Week start weekday (`1` = Mon, `7` = Sun).
  final int weekStartDay;

  /// Financial year start month (`1..12`, default `4` April).
  final int fyStartMonth;

  /// Default dashboard period.
  final SpendingPeriod defaultPeriod;

  /// Accessibility reduce-motion flag.
  final bool reduceMotion;

  /// Accessibility high-contrast borders & labels flag.
  final bool highContrast;

  /// Track incoming credits/refunds separately.
  final bool includeCredits;

  /// Require PIN/biometric app lock on launch/resume.
  final bool appLockEnabled;

  /// Allow biometric unlock via `local_auth`.
  final bool biometricLockEnabled;

  /// Mask monetary amounts (`₹•••••`) until tapped.
  final bool hideAmountsByDefault;

  /// Apply `FLAG_SECURE` / privacy shield in Android Recents.
  final bool privacyRecentsBlur;

  /// Whether initial onboarding & permission setup finished.
  final bool onboardingCompleted;

  /// Serializes settings into a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'themeMode': themeMode.name,
    'accentColorValue': accentColorValue,
    'useDynamicColor': useDynamicColor,
    'terminalPaletteId': terminalPaletteId,
    'borderStyle': borderStyle.name,
    'asciiChartsEnabled': asciiChartsEnabled,
    'showPromptChrome': showPromptChrome,
    'fontFamily': fontFamily,
    'textScale': textScale,
    'cardRadius': cardRadius,
    'listDensity': listDensity.name,
    'homeWidgetOrder': homeWidgetOrder.map((w) => w.name).toList(),
    'hiddenHomeWidgets': hiddenHomeWidgets.map((w) => w.name).toList(),
    'defaultChartType': defaultChartType.name,
    'chartPaletteName': chartPaletteName,
    'animateCharts': animateCharts,
    'indianGrouping': indianGrouping,
    'compactCurrency': compactCurrency,
    'weekStartDay': weekStartDay,
    'fyStartMonth': fyStartMonth,
    'defaultPeriod': defaultPeriod.name,
    'reduceMotion': reduceMotion,
    'highContrast': highContrast,
    'includeCredits': includeCredits,
    'appLockEnabled': appLockEnabled,
    'biometricLockEnabled': biometricLockEnabled,
    'hideAmountsByDefault': hideAmountsByDefault,
    'privacyRecentsBlur': privacyRecentsBlur,
    'onboardingCompleted': onboardingCompleted,
  };

  /// Serializes only the visual theme portion for shareable JSON presets.
  String toThemePresetJson(String presetName) => jsonEncode(<String, Object?>{
    'name': presetName,
    'version': 2,
    'themeMode': themeMode.name,
    'accentColorValue': accentColorValue,
    'terminalPaletteId': terminalPaletteId,
    'borderStyle': borderStyle.name,
    'asciiChartsEnabled': asciiChartsEnabled,
    'showPromptChrome': showPromptChrome,
    'fontFamily': fontFamily,
    'cardRadius': cardRadius,
    'chartPaletteName': chartPaletteName,
  });

  /// Restores [AppearanceSettings] from JSON (supporting legacy keys gracefully).
  factory AppearanceSettings.fromJson(Map<String, Object?> json) {
    T enumByName<T extends Enum>(List<T> values, String? name, T fallback) {
      if (name == null) return fallback;
      return values.firstWhere((e) => e.name == name, orElse: () => fallback);
    }

    final orderRaw = (json['homeWidgetOrder'] as List<dynamic>?)
        ?.whereType<String>()
        .map(
          (n) => enumByName(
            DashboardWidgetId.values,
            n,
            DashboardWidgetId.heroCard,
          ),
        )
        .toSet()
        .toList();
    final order = (orderRaw != null && orderRaw.length == DashboardWidgetId.values.length)
        ? orderRaw
        : DashboardWidgetId.values;

    final hiddenRaw = (json['hiddenHomeWidgets'] as List<dynamic>?)
        ?.whereType<String>()
        .map(
          (n) => enumByName(
            DashboardWidgetId.values,
            n,
            DashboardWidgetId.heroCard,
          ),
        )
        .toSet();

    final legacyWallpaper = json['wallpaperPresetId'] as String?;
    final resolvedPaletteId = (json['terminalPaletteId'] as String?) ??
        (legacyWallpaper != null
            ? TerminalPalettes.resolve(legacyWallpaper).id
            : 'claude_obsidian');

    final rawRadius = (json['cardRadius'] as num?)?.toDouble();
    final clampedRadius = rawRadius == null
        ? AppTokens.defaultCardRadius
        : rawRadius.clamp(AppTokens.minCardRadius, AppTokens.maxCardRadius);

    return AppearanceSettings(
      themeMode: enumByName(
        AppThemeMode.values,
        json['themeMode'] as String?,
        AppThemeMode.dark,
      ),
      accentColorValue:
          (json['accentColorValue'] as num?)?.toInt() ?? 0xFFE07A5F,
      useDynamicColor: (json['useDynamicColor'] as bool?) ?? false,
      terminalPaletteId: resolvedPaletteId,
      borderStyle: enumByName(
        TerminalBorderStyle.values,
        json['borderStyle'] as String?,
        TerminalBorderStyle.roundedBox,
      ),
      asciiChartsEnabled: (json['asciiChartsEnabled'] as bool?) ?? true,
      showPromptChrome: (json['showPromptChrome'] as bool?) ?? true,
      fontFamily: (json['fontFamily'] as String?) ?? 'Inter',
      textScale: ((json['textScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.85,
        1.25,
      ),
      cardRadius: clampedRadius,
      listDensity: enumByName(
        ListDensity.values,
        json['listDensity'] as String?,
        ListDensity.comfortable,
      ),
      homeWidgetOrder: order,
      hiddenHomeWidgets: hiddenRaw ?? const <DashboardWidgetId>{},
      defaultChartType: enumByName(
        DashboardChartType.values,
        json['defaultChartType'] as String?,
        DashboardChartType.bar,
      ),
      chartPaletteName: (json['chartPaletteName'] as String?) ?? 'Claude',
      animateCharts: (json['animateCharts'] as bool?) ?? true,
      indianGrouping: (json['indianGrouping'] as bool?) ?? true,
      compactCurrency: (json['compactCurrency'] as bool?) ?? false,
      weekStartDay: (json['weekStartDay'] as num?)?.toInt() ?? DateTime.monday,
      fyStartMonth: (json['fyStartMonth'] as num?)?.toInt() ?? 4,
      defaultPeriod: enumByName(
        SpendingPeriod.values,
        json['defaultPeriod'] as String?,
        SpendingPeriod.month,
      ),
      reduceMotion: (json['reduceMotion'] as bool?) ?? false,
      highContrast: (json['highContrast'] as bool?) ??
          (json['reduceTransparency'] as bool?) ??
          false,
      includeCredits: (json['includeCredits'] as bool?) ?? false,
      appLockEnabled: (json['appLockEnabled'] as bool?) ?? false,
      biometricLockEnabled: (json['biometricLockEnabled'] as bool?) ?? false,
      hideAmountsByDefault: (json['hideAmountsByDefault'] as bool?) ?? false,
      privacyRecentsBlur: (json['privacyRecentsBlur'] as bool?) ?? true,
      onboardingCompleted: (json['onboardingCompleted'] as bool?) ?? false,
    );
  }

  /// Merges an imported theme preset JSON over the current non-visual settings.
  AppearanceSettings mergeThemePresetJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, Object?>;
    final parsed = AppearanceSettings.fromJson(decoded);
    return copyWith(
      themeMode: parsed.themeMode,
      accentColorValue: parsed.accentColorValue,
      terminalPaletteId: parsed.terminalPaletteId,
      borderStyle: parsed.borderStyle,
      asciiChartsEnabled: parsed.asciiChartsEnabled,
      showPromptChrome: parsed.showPromptChrome,
      fontFamily: parsed.fontFamily,
      cardRadius: parsed.cardRadius,
      chartPaletteName: parsed.chartPaletteName,
    );
  }

  /// Creates a modified copy of [AppearanceSettings].
  AppearanceSettings copyWith({
    AppThemeMode? themeMode,
    int? accentColorValue,
    bool? useDynamicColor,
    String? terminalPaletteId,
    TerminalBorderStyle? borderStyle,
    bool? asciiChartsEnabled,
    bool? showPromptChrome,
    String? fontFamily,
    double? textScale,
    double? cardRadius,
    ListDensity? listDensity,
    List<DashboardWidgetId>? homeWidgetOrder,
    Set<DashboardWidgetId>? hiddenHomeWidgets,
    DashboardChartType? defaultChartType,
    String? chartPaletteName,
    bool? animateCharts,
    bool? indianGrouping,
    bool? compactCurrency,
    int? weekStartDay,
    int? fyStartMonth,
    SpendingPeriod? defaultPeriod,
    bool? reduceMotion,
    bool? highContrast,
    bool? includeCredits,
    bool? appLockEnabled,
    bool? biometricLockEnabled,
    bool? hideAmountsByDefault,
    bool? privacyRecentsBlur,
    bool? onboardingCompleted,
  }) {
    return AppearanceSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      terminalPaletteId: terminalPaletteId ?? this.terminalPaletteId,
      borderStyle: borderStyle ?? this.borderStyle,
      asciiChartsEnabled: asciiChartsEnabled ?? this.asciiChartsEnabled,
      showPromptChrome: showPromptChrome ?? this.showPromptChrome,
      fontFamily: fontFamily ?? this.fontFamily,
      textScale: textScale ?? this.textScale,
      cardRadius: cardRadius ?? this.cardRadius,
      listDensity: listDensity ?? this.listDensity,
      homeWidgetOrder: homeWidgetOrder ?? this.homeWidgetOrder,
      hiddenHomeWidgets: hiddenHomeWidgets ?? this.hiddenHomeWidgets,
      defaultChartType: defaultChartType ?? this.defaultChartType,
      chartPaletteName: chartPaletteName ?? this.chartPaletteName,
      animateCharts: animateCharts ?? this.animateCharts,
      indianGrouping: indianGrouping ?? this.indianGrouping,
      compactCurrency: compactCurrency ?? this.compactCurrency,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      fyStartMonth: fyStartMonth ?? this.fyStartMonth,
      defaultPeriod: defaultPeriod ?? this.defaultPeriod,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      highContrast: highContrast ?? this.highContrast,
      includeCredits: includeCredits ?? this.includeCredits,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      hideAmountsByDefault: hideAmountsByDefault ?? this.hideAmountsByDefault,
      privacyRecentsBlur: privacyRecentsBlur ?? this.privacyRecentsBlur,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  /// Six curated built-in terminal theme presets.
  static List<({String name, AppearanceSettings settings})> get builtInPresets =>
      <({String name, AppearanceSettings settings})>[
        (
          name: 'Claude Obsidian',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.dark,
            accentColorValue: 0xFFE07A5F,
            terminalPaletteId: 'claude_obsidian',
            borderStyle: TerminalBorderStyle.roundedBox,
            cardRadius: 8,
            chartPaletteName: 'Claude',
          ),
        ),
        (
          name: 'Paper Ledger',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.light,
            accentColorValue: 0xFFC85A3F,
            terminalPaletteId: 'paper_ledger',
            borderStyle: TerminalBorderStyle.hairline,
            cardRadius: 10,
            chartPaletteName: 'Claude',
          ),
        ),
        (
          name: 'Phosphor Matrix',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.dark,
            accentColorValue: 0xFF34D399,
            terminalPaletteId: 'phosphor_matrix',
            borderStyle: TerminalBorderStyle.sharpGrid,
            fontFamily: 'JetBrainsMono',
            cardRadius: 0,
            chartPaletteName: 'Phosphor',
          ),
        ),
        (
          name: 'Tokyo Slate',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.dark,
            accentColorValue: 0xFF38BDF8,
            terminalPaletteId: 'tokyo_slate',
            borderStyle: TerminalBorderStyle.roundedBox,
            cardRadius: 8,
            chartPaletteName: 'Tokyo',
          ),
        ),
        (
          name: 'Amber CRT',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.amoled,
            accentColorValue: 0xFFF59E0B,
            terminalPaletteId: 'amber_crt',
            borderStyle: TerminalBorderStyle.sharpGrid,
            fontFamily: 'JetBrainsMono',
            cardRadius: 0,
            chartPaletteName: 'Claude',
          ),
        ),
        (
          name: 'Mono Ink',
          settings: const AppearanceSettings(
            themeMode: AppThemeMode.amoled,
            accentColorValue: 0xFFE2E8F0,
            terminalPaletteId: 'mono_ink',
            borderStyle: TerminalBorderStyle.hairline,
            cardRadius: 6,
            chartPaletteName: 'Mono',
          ),
        ),
      ];
}
