import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Theme brightness and AMOLED preference modes.
enum AppThemeMode {
  /// Follow system light/dark setting.
  system,

  /// Warm paper-light terminal ledger theme.
  light,

  /// Deep obsidian terminal theme.
  dark,

  /// Pure `#000000` AMOLED battery-saving terminal theme.
  amoled,
}

/// Builds the Material 3 [ThemeData] configured for Paisa.sh Terminal UI.
class AppTheme {
  const AppTheme._();

  /// Constructs a [ThemeData] from the active [brightness], [accentColor],
  /// [fontFamily], [backgroundColor], [surfaceColor], and [borderColor].
  static ThemeData build({
    required Brightness brightness,
    required Color accentColor,
    required String fontFamily,
    Color? backgroundColor,
    Color? surfaceColor,
    Color? borderColor,
    bool amoled = false,
  }) {
    final isDark = brightness == Brightness.dark;
    final bg = amoled
        ? Colors.black
        : (backgroundColor ??
            (isDark ? const Color(0xFF111318) : const Color(0xFFF7F5F0)));
    final surface = amoled
        ? const Color(0xFF0A0B0E)
        : (surfaceColor ??
            (isDark ? const Color(0xFF171A21) : const Color(0xFFFFFFFF)));
    final border = borderColor ??
        (isDark ? const Color(0xFF2B313C) : const Color(0xFFD6D1C7));

    final baseScheme = ColorScheme.fromSeed(
      seedColor: accentColor,
      brightness: brightness,
      surface: surface,
    );

    final colorScheme = baseScheme.copyWith(
      primary: accentColor,
      onPrimary: accentColor.computeLuminance() > 0.179
          ? const Color(0xFF111318)
          : Colors.white,
      surface: surface,
      onSurface: isDark ? const Color(0xFFE6EDF3) : const Color(0xFF14171F),
      outline: border,
      outlineVariant: border.withValues(alpha: 0.65),
    );

    final textTheme = AppTokens.buildTextTheme(
      fontFamily: fontFamily,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      iconTheme: IconThemeData(
        color: isDark ? const Color(0xFFE6EDF3) : const Color(0xFF14171F),
        size: 20,
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF1E222B) : const Color(0xFF14171F),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: const Color(0xFFE6EDF3),
          fontFamily: AppTokens.monoFontFamily,
        ),
        actionTextColor: accentColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.controlRadius),
          side: BorderSide(color: accentColor.withValues(alpha: 0.55)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
