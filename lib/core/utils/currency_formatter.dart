import 'package:intl/intl.dart';

/// Formats integer paise values into Indian Rupee strings.
class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _indianFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _indianWholeFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _internationalFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _internationalWholeFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// Formats [amountPaise] (e.g. `12345600` -> `₹1,23,456.00`).
  static String formatPaise(
    int amountPaise, {
    bool useIndianGrouping = true,
    bool compact = false,
    bool showDecimals = true,
    bool masked = false,
    bool showPlusSign = false,
  }) {
    if (masked) {
      return '₹•••••';
    }

    final isNegative = amountPaise < 0;
    final absRupees = amountPaise.abs() / 100.0;
    final sign = isNegative ? '-' : (showPlusSign && amountPaise > 0 ? '+' : '');

    if (compact) {
      return '$sign${_formatCompact(absRupees, useIndianGrouping: useIndianGrouping)}';
    }

    final hasFraction = amountPaise.abs() % 100 != 0;
    final formatter = switch ((useIndianGrouping, showDecimals || hasFraction)) {
      (true, true) => _indianFormat,
      (true, false) => _indianWholeFormat,
      (false, true) => _internationalFormat,
      (false, false) => _internationalWholeFormat,
    };

    return '$sign${formatter.format(absRupees)}';
  }

  static String _formatCompact(double rupees, {required bool useIndianGrouping}) {
    if (useIndianGrouping) {
      if (rupees >= 10000000) {
        return '₹${_trimTrailingZero(rupees / 10000000)}Cr';
      }
      if (rupees >= 100000) {
        return '₹${_trimTrailingZero(rupees / 100000)}L';
      }
      if (rupees >= 1000) {
        return '₹${_trimTrailingZero(rupees / 1000)}K';
      }
      return '₹${_trimTrailingZero(rupees)}';
    } else {
      if (rupees >= 1000000) {
        return '₹${_trimTrailingZero(rupees / 1000000)}M';
      }
      if (rupees >= 1000) {
        return '₹${_trimTrailingZero(rupees / 1000)}K';
      }
      return '₹${_trimTrailingZero(rupees)}';
    }
  }

  static String _trimTrailingZero(double value) {
    final formatted = value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
    return formatted.endsWith('.0')
        ? formatted.substring(0, formatted.length - 2)
        : formatted;
  }
}
