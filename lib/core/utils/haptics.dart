import 'package:flutter/services.dart';

/// Centralized haptic feedback helper honoring user interaction intensity.
class AppHaptics {
  const AppHaptics._();

  /// Subtle tick for switches, chips, and segmented controls.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Light impact for terminal button taps and card presses.
  static Future<void> light() => HapticFeedback.lightImpact();

  /// Medium impact for destructive or commit actions (hide, save, rule apply).
  static Future<void> medium() => HapticFeedback.mediumImpact();
}
