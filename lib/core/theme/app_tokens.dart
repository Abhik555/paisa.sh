import 'package:material_ui/material_ui.dart';

/// Design tokens on an 8pt spatial grid for Paisa.sh Terminal UI.
class AppTokens {
  const AppTokens._();

  /// 4pt micro spacing.
  static const double space4 = 4;

  /// 8pt base spacing unit.
  static const double space8 = 8;

  /// 12pt compact spacing.
  static const double space12 = 12;

  /// 16pt standard spacing.
  static const double space16 = 16;

  /// 20pt comfortable spacing.
  static const double space20 = 20;

  /// 24pt section spacing.
  static const double space24 = 24;

  /// 32pt hero spacing.
  static const double space32 = 32;

  /// Minimum interactive touch target per Android accessibility guidelines.
  static const double minTouchTarget = 48;

  /// Default terminal card corner radius (0–16dp range).
  static const double defaultCardRadius = 8;

  /// Minimum user-configurable card corner radius (sharp 0dp TUI grid).
  static const double minCardRadius = 0;

  /// Maximum user-configurable card corner radius.
  static const double maxCardRadius = 16;

  /// Compact button/chip radius (`6dp` tool aesthetic).
  static const double controlRadius = 6;

  /// Monospace font family bundled offline.
  static const String monoFontFamily = 'JetBrainsMono';

  /// Standard crisp animation duration for state transitions.
  static const Duration fastDuration = Duration(milliseconds: 160);

  /// Standard spring description for responsive press interactions.
  static const SpringDescription snappySpring = SpringDescription(
    mass: 1.0,
    stiffness: 460.0,
    damping: 32.0,
  );

  /// Curated terminal accent color swatches for Terminal Studio.
  static const List<Color> accentPresets = <Color>[
    Color(0xFFE07A5F), // Claude Terracotta
    Color(0xFF4ADE80), // Phosphor Mint
    Color(0xFF38BDF8), // Tokyo Cyan
    Color(0xFFF59E0B), // Amber CRT
    Color(0xFFA78BFA), // Cobalt Violet
    Color(0xFFF87171), // Coral Alert
    Color(0xFF2DD4BF), // Teal Terminal
    Color(0xFFE2E8F0), // Chalk Mono
  ];

  /// Chart color palettes users can choose in Terminal Studio.
  static const Map<String, List<Color>> chartPalettes = <String, List<Color>>{
    'Claude': <Color>[
      Color(0xFFE07A5F),
      Color(0xFF4ADE80),
      Color(0xFF38BDF8),
      Color(0xFFFBBF24),
      Color(0xFFA78BFA),
      Color(0xFF2DD4BF),
      Color(0xFFF87171),
      Color(0xFF94A3B8),
    ],
    'Phosphor': <Color>[
      Color(0xFF4ADE80),
      Color(0xFF2DD4BF),
      Color(0xFF34D399),
      Color(0xFFA3E635),
      Color(0xFF38BDF8),
      Color(0xFFFBBF24),
      Color(0xFF818CF8),
      Color(0xFF94A3B8),
    ],
    'Tokyo': <Color>[
      Color(0xFF38BDF8),
      Color(0xFFA78BFA),
      Color(0xFFF472B6),
      Color(0xFF4ADE80),
      Color(0xFFFBBF24),
      Color(0xFFE07A5F),
      Color(0xFF2DD4BF),
      Color(0xFF94A3B8),
    ],
    'Mono': <Color>[
      Color(0xFFE6EDF3),
      Color(0xFF9BA3B0),
      Color(0xFF6E7681),
      Color(0xFF484F58),
      Color(0xFFCBD5E1),
      Color(0xFF30363D),
      Color(0xFFF8FAFC),
      Color(0xFF1F242D),
    ],
  };

  /// Resolves a chart palette by [name], falling back cleanly to `'Claude'`
  /// for legacy or unknown names.
  static List<Color> resolveChartPalette(String name) {
    return switch (name) {
      'Claude' || 'Aurora' => chartPalettes['Claude']!,
      'Phosphor' || 'Emerald' => chartPalettes['Phosphor']!,
      'Tokyo' || 'Sunset' => chartPalettes['Tokyo']!,
      'Mono' => chartPalettes['Mono']!,
      _ => chartPalettes[name] ?? chartPalettes['Claude']!,
    };
  }

  /// Builds a crisp Material 3 [TextTheme] with tabular numerals for currency.
  static TextTheme buildTextTheme({
    required String fontFamily,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseColor = isDark
        ? const Color(0xFFE6EDF3)
        : const Color(0xFF14171F);
    final mutedColor = isDark
        ? const Color(0xFF9BA3B0)
        : const Color(0xFF4B5563);

    const tabular = <FontFeature>[FontFeature.tabularFigures()];

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: monoFontFamily,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        height: 1.12,
        color: baseColor,
        fontFeatures: tabular,
      ),
      displayMedium: TextStyle(
        fontFamily: monoFontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.16,
        color: baseColor,
        fontFeatures: tabular,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.25,
        color: baseColor,
        fontFeatures: tabular,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
        color: baseColor,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: baseColor,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: baseColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.42,
        color: mutedColor,
      ),
      labelLarge: TextStyle(
        fontFamily: monoFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: baseColor,
        fontFeatures: tabular,
      ),
      labelSmall: TextStyle(
        fontFamily: monoFontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
        color: mutedColor,
        fontFeatures: tabular,
      ),
    );
  }
}
