import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Border geometry style for terminal containers and boxes.
enum TerminalBorderStyle {
  /// Softly rounded `8dp` corners echoing `╭─╮` box-drawing frames.
  roundedBox,

  /// Zero-radius `0dp` sharp grid corners echoing `┌─┐` TUI panels.
  sharpGrid,

  /// Minimal `10dp` clean hairline panels with lighter border contrast.
  hairline,
}

/// Curated terminal palette presets.
class TerminalPaletteSpec {
  /// Creates a [TerminalPaletteSpec].
  const TerminalPaletteSpec({
    required this.id,
    required this.label,
    required this.brightness,
    required this.backgroundColor,
    required this.surfaceColor,
    required this.surfaceAltColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.mutedForegroundColor,
    required this.defaultAccentColor,
    required this.positiveColor,
    required this.negativeColor,
    required this.warningColor,
  });

  /// Identifier stored in settings.
  final String id;

  /// Human-readable preset name.
  final String label;

  /// Base brightness.
  final Brightness brightness;

  /// Main canvas background.
  final Color backgroundColor;

  /// Primary card / panel background.
  final Color surfaceColor;

  /// Recessed well / code block / prompt background.
  final Color surfaceAltColor;

  /// Crisp 1px border color.
  final Color borderColor;

  /// Primary readable ink color.
  final Color foregroundColor;

  /// Secondary muted ink color (`>= 4.5:1` contrast).
  final Color mutedForegroundColor;

  /// Default accent color for this palette.
  final Color defaultAccentColor;

  /// Positive / credit / healthy semantic color.
  final Color positiveColor;

  /// Negative / debit / critical semantic color.
  final Color negativeColor;

  /// Warning / 80% threshold semantic color.
  final Color warningColor;
}

/// Built-in terminal color palettes.
class TerminalPalettes {
  const TerminalPalettes._();

  /// Claude Code inspired obsidian slate & terracotta.
  static const TerminalPaletteSpec claudeObsidian = TerminalPaletteSpec(
    id: 'claude_obsidian',
    label: 'Claude Obsidian',
    brightness: Brightness.dark,
    backgroundColor: Color(0xFF111318),
    surfaceColor: Color(0xFF171A21),
    surfaceAltColor: Color(0xFF1D212A),
    borderColor: Color(0xFF2B313C),
    foregroundColor: Color(0xFFE6EDF3),
    mutedForegroundColor: Color(0xFF9BA3B0),
    defaultAccentColor: Color(0xFFE07A5F),
    positiveColor: Color(0xFF4ADE80),
    negativeColor: Color(0xFFF87171),
    warningColor: Color(0xFFFBBF24),
  );

  /// Crisp daylight warm paper terminal ledger.
  static const TerminalPaletteSpec paperLedger = TerminalPaletteSpec(
    id: 'paper_ledger',
    label: 'Paper Ledger',
    brightness: Brightness.light,
    backgroundColor: Color(0xFFF7F5F0),
    surfaceColor: Color(0xFFFFFFFF),
    surfaceAltColor: Color(0xFFEFECE4),
    borderColor: Color(0xFFD6D1C7),
    foregroundColor: Color(0xFF14171F),
    mutedForegroundColor: Color(0xFF4B5563),
    defaultAccentColor: Color(0xFFC85A3F),
    positiveColor: Color(0xFF15803D),
    negativeColor: Color(0xFFB91C1C),
    warningColor: Color(0xFFB45309),
  );

  /// Deep phosphor green CRT terminal.
  static const TerminalPaletteSpec phosphorMatrix = TerminalPaletteSpec(
    id: 'phosphor_matrix',
    label: 'Phosphor Matrix',
    brightness: Brightness.dark,
    backgroundColor: Color(0xFF090D0B),
    surfaceColor: Color(0xFF0F1613),
    surfaceAltColor: Color(0xFF141F1A),
    borderColor: Color(0xFF21382E),
    foregroundColor: Color(0xFFE4F2EA),
    mutedForegroundColor: Color(0xFF8CAE9C),
    defaultAccentColor: Color(0xFF34D399),
    positiveColor: Color(0xFF4ADE80),
    negativeColor: Color(0xFFF87171),
    warningColor: Color(0xFFFBBF24),
  );

  /// Deep indigo-slate Tokyo terminal.
  static const TerminalPaletteSpec tokyoSlate = TerminalPaletteSpec(
    id: 'tokyo_slate',
    label: 'Tokyo Slate',
    brightness: Brightness.dark,
    backgroundColor: Color(0xFF0F131D),
    surfaceColor: Color(0xFF161B28),
    surfaceAltColor: Color(0xFF1D2436),
    borderColor: Color(0xFF2A334B),
    foregroundColor: Color(0xFFE2E8F5),
    mutedForegroundColor: Color(0xFF94A3C4),
    defaultAccentColor: Color(0xFF38BDF8),
    positiveColor: Color(0xFF4ADE80),
    negativeColor: Color(0xFFFB7185),
    warningColor: Color(0xFFFBBF24),
  );

  /// Pure black AMOLED amber CRT monitor.
  static const TerminalPaletteSpec amberCrt = TerminalPaletteSpec(
    id: 'amber_crt',
    label: 'Amber CRT',
    brightness: Brightness.dark,
    backgroundColor: Color(0xFF000000),
    surfaceColor: Color(0xFF0C0A07),
    surfaceAltColor: Color(0xFF15110B),
    borderColor: Color(0xFF332818),
    foregroundColor: Color(0xFFF7EFE2),
    mutedForegroundColor: Color(0xFFB8A68E),
    defaultAccentColor: Color(0xFFF59E0B),
    positiveColor: Color(0xFF4ADE80),
    negativeColor: Color(0xFFF87171),
    warningColor: Color(0xFFFBBF24),
  );

  /// High-contrast monochrome ink AMOLED.
  static const TerminalPaletteSpec monoInk = TerminalPaletteSpec(
    id: 'mono_ink',
    label: 'Mono Ink',
    brightness: Brightness.dark,
    backgroundColor: Color(0xFF000000),
    surfaceColor: Color(0xFF0B0C0E),
    surfaceAltColor: Color(0xFF14161A),
    borderColor: Color(0xFF2D3139),
    foregroundColor: Color(0xFFF8FAFC),
    mutedForegroundColor: Color(0xFF9CA3AF),
    defaultAccentColor: Color(0xFFE2E8F0),
    positiveColor: Color(0xFF4ADE80),
    negativeColor: Color(0xFFF87171),
    warningColor: Color(0xFFFBBF24),
  );

  /// All available palette specifications.
  static const List<TerminalPaletteSpec> all = <TerminalPaletteSpec>[
    claudeObsidian,
    paperLedger,
    phosphorMatrix,
    tokyoSlate,
    amberCrt,
    monoInk,
  ];

  /// Looks up a palette by [id] (handling legacy wallpaper preset IDs gracefully).
  static TerminalPaletteSpec resolve(String id, {Brightness? brightness}) {
    for (final spec in all) {
      if (spec.id == id) return spec;
    }
    return switch (id) {
      'oceanic' => paperLedger,
      'emerald' => phosphorMatrix,
      'midnight' || 'aurora' => tokyoSlate,
      'sunset' => amberCrt,
      'mono' => monoInk,
      _ => brightness == Brightness.light ? paperLedger : claudeObsidian,
    };
  }
}

/// Immutable theme data consumed by all `Terminal*` widgets.
@immutable
class TerminalThemeData {
  /// Creates a [TerminalThemeData].
  const TerminalThemeData({
    this.brightness = Brightness.dark,
    this.isAmoled = false,
    this.paletteId = 'claude_obsidian',
    this.backgroundColor = const Color(0xFF111318),
    this.surfaceColor = const Color(0xFF171A21),
    this.surfaceAltColor = const Color(0xFF1D212A),
    this.borderColor = const Color(0xFF2B313C),
    this.foregroundColor = const Color(0xFFE6EDF3),
    this.mutedForegroundColor = const Color(0xFF9BA3B0),
    this.accentColor = const Color(0xFFE07A5F),
    this.positiveColor = const Color(0xFF4ADE80),
    this.negativeColor = const Color(0xFFF87171),
    this.warningColor = const Color(0xFFFBBF24),
    this.monoFontFamily = AppTokens.monoFontFamily,
    this.uiFontFamily = 'Inter',
    this.cornerRadius = AppTokens.defaultCardRadius,
    this.borderStyle = TerminalBorderStyle.roundedBox,
    this.asciiChartsEnabled = true,
    this.showPromptChrome = true,
    this.reduceMotion = false,
    this.highContrast = false,
  });

  /// Builds a [TerminalThemeData] from a [TerminalPaletteSpec] and overrides.
  factory TerminalThemeData.fromSpec(
    TerminalPaletteSpec spec, {
    Color? accentOverride,
    String uiFontFamily = 'Inter',
    double cornerRadius = AppTokens.defaultCardRadius,
    TerminalBorderStyle borderStyle = TerminalBorderStyle.roundedBox,
    bool asciiChartsEnabled = true,
    bool showPromptChrome = true,
    bool reduceMotion = false,
    bool highContrast = false,
    bool amoled = false,
  }) {
    final isDark = spec.brightness == Brightness.dark;
    final bg = amoled && isDark ? Colors.black : spec.backgroundColor;
    final surface = amoled && isDark ? const Color(0xFF0A0B0E) : spec.surfaceColor;
    final border = highContrast
        ? (isDark ? const Color(0xFF4B5563) : const Color(0xFF6B7280))
        : spec.borderColor;

    return TerminalThemeData(
      brightness: spec.brightness,
      isAmoled: amoled && isDark,
      paletteId: spec.id,
      backgroundColor: bg,
      surfaceColor: surface,
      surfaceAltColor: spec.surfaceAltColor,
      borderColor: border,
      foregroundColor: spec.foregroundColor,
      mutedForegroundColor: highContrast
          ? spec.foregroundColor.withValues(alpha: 0.85)
          : spec.mutedForegroundColor,
      accentColor: accentOverride ?? spec.defaultAccentColor,
      positiveColor: spec.positiveColor,
      negativeColor: spec.negativeColor,
      warningColor: spec.warningColor,
      uiFontFamily: uiFontFamily,
      cornerRadius:
          borderStyle == TerminalBorderStyle.sharpGrid ? 0 : cornerRadius,
      borderStyle: borderStyle,
      asciiChartsEnabled: asciiChartsEnabled,
      showPromptChrome: showPromptChrome,
      reduceMotion: reduceMotion,
      highContrast: highContrast,
    );
  }

  /// Active brightness.
  final Brightness brightness;

  /// Pure black AMOLED canvas toggle.
  final bool isAmoled;

  /// Palette ID.
  final String paletteId;

  /// Scaffold canvas background.
  final Color backgroundColor;

  /// Elevated card/panel surface.
  final Color surfaceColor;

  /// Inset terminal well / prompt bar background.
  final Color surfaceAltColor;

  /// Crisp 1px hairline border color.
  final Color borderColor;

  /// High-contrast primary ink.
  final Color foregroundColor;

  /// Secondary ink color.
  final Color mutedForegroundColor;

  /// Primary interactive accent color.
  final Color accentColor;

  /// Positive/inflow semantic color.
  final Color positiveColor;

  /// Negative/outflow semantic color.
  final Color negativeColor;

  /// Warning threshold semantic color.
  final Color warningColor;

  /// Bundled monospace font family.
  final String monoFontFamily;

  /// Active UI font family.
  final String uiFontFamily;

  /// Corner radius for cards (`0` in sharpGrid, otherwise `cornerRadius`).
  final double cornerRadius;

  /// Active border geometry style.
  final TerminalBorderStyle borderStyle;

  /// Enables ASCII sparklines & block bars.
  final bool asciiChartsEnabled;

  /// Enables Claude Code `> paisa.sh` / `● Read()` / `⎿` syntax prefixes.
  final bool showPromptChrome;

  /// Disables entrance/pulse animations when `true`.
  final bool reduceMotion;

  /// Strengthens border and muted text contrast when `true`.
  final bool highContrast;

  /// Effective radius for cards respecting [borderStyle].
  double get effectiveRadius =>
      borderStyle == TerminalBorderStyle.sharpGrid ? 0 : cornerRadius;

  /// Effective radius for small interactive controls (chips, buttons, fields).
  double get controlRadius => borderStyle == TerminalBorderStyle.sharpGrid
      ? 0
      : AppTokens.controlRadius;

  /// Contrast-safe foreground color on top of [accentColor] (`>= 4.5:1`).
  Color get onAccentColor => accentColor.computeLuminance() > 0.179
      ? const Color(0xFF111318)
      : Colors.white;

  /// Standard monospace text style helper.
  TextStyle monoStyle({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? foregroundColor,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerminalThemeData &&
          brightness == other.brightness &&
          isAmoled == other.isAmoled &&
          paletteId == other.paletteId &&
          backgroundColor == other.backgroundColor &&
          surfaceColor == other.surfaceColor &&
          surfaceAltColor == other.surfaceAltColor &&
          borderColor == other.borderColor &&
          foregroundColor == other.foregroundColor &&
          mutedForegroundColor == other.mutedForegroundColor &&
          accentColor == other.accentColor &&
          positiveColor == other.positiveColor &&
          negativeColor == other.negativeColor &&
          warningColor == other.warningColor &&
          uiFontFamily == other.uiFontFamily &&
          cornerRadius == other.cornerRadius &&
          borderStyle == other.borderStyle &&
          asciiChartsEnabled == other.asciiChartsEnabled &&
          showPromptChrome == other.showPromptChrome &&
          reduceMotion == other.reduceMotion &&
          highContrast == other.highContrast;

  @override
  int get hashCode => Object.hash(
        brightness,
        isAmoled,
        paletteId,
        backgroundColor,
        surfaceColor,
        surfaceAltColor,
        borderColor,
        foregroundColor,
        mutedForegroundColor,
        accentColor,
        positiveColor,
        negativeColor,
        warningColor,
        uiFontFamily,
        cornerRadius,
        borderStyle,
        asciiChartsEnabled,
        showPromptChrome,
        reduceMotion,
        highContrast,
      );
}

/// Inherited theme provider exposing [TerminalThemeData].
class TerminalTheme extends InheritedWidget {
  /// Creates a [TerminalTheme] scope.
  const TerminalTheme({
    required this.data,
    required super.child,
    super.key,
  });

  /// Active theme configuration.
  final TerminalThemeData data;

  /// Resolves the nearest [TerminalThemeData] or falls back to a brightness-matched
  /// default [TerminalPaletteSpec].
  static TerminalThemeData of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<TerminalTheme>();
    if (inherited != null) return inherited.data;
    final brightness = Theme.of(context).brightness;
    return TerminalThemeData.fromSpec(
      brightness == Brightness.light
          ? TerminalPalettes.paperLedger
          : TerminalPalettes.claudeObsidian,
    );
  }

  @override
  bool updateShouldNotify(TerminalTheme oldWidget) => data != oldWidget.data;
}
