import 'package:material_ui/material_ui.dart';

import 'terminal_theme.dart';

/// Terminal category icon badge mapping category names to consistent Material
/// vector icons with a 1px tinted border (avoiding emoji-as-UI-icon chrome).
class CategoryBadge extends StatelessWidget {
  /// Creates a [CategoryBadge].
  const CategoryBadge({
    required this.categoryName,
    required this.colorValue,
    this.iconText,
    this.size = 40,
    super.key,
  });

  /// Category display name used to pick the semantic vector icon.
  final String categoryName;

  /// Optional legacy icon text stored in DB.
  final String? iconText;

  /// Category ARGB color value.
  final int colorValue;

  /// Square badge dimension.
  final double size;

  /// Maps a category name to a crisp Material icon with consistent weight.
  static IconData iconForCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('food') || lower.contains('dining')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('grocer')) {
      return Icons.local_grocery_store_rounded;
    }
    if (lower.contains('transport') || lower.contains('fuel')) {
      return Icons.directions_car_rounded;
    }
    if (lower.contains('shop')) {
      return Icons.shopping_bag_rounded;
    }
    if (lower.contains('bill') || lower.contains('utilit')) {
      return Icons.bolt_rounded;
    }
    if (lower.contains('sub')) {
      return Icons.autorenew_rounded;
    }
    if (lower.contains('entertain')) {
      return Icons.movie_rounded;
    }
    if (lower.contains('health') || lower.contains('pharm')) {
      return Icons.local_pharmacy_rounded;
    }
    if (lower.contains('travel')) {
      return Icons.flight_rounded;
    }
    if (lower.contains('transfer')) {
      return Icons.swap_horiz_rounded;
    }
    return Icons.label_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final tint = Color(colorValue);

    return Semantics(
      label: categoryName,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(theme.controlRadius),
          border: Border.all(
            color: tint.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        child: Icon(
          iconForCategory(categoryName),
          size: size * 0.48,
          color: tint,
        ),
      ),
    );
  }
}
