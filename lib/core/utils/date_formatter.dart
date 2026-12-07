import 'package:intl/intl.dart';

/// Supported dashboard and filter date periods.
enum SpendingPeriod {
  /// Current calendar day.
  today,

  /// Current week (respecting configured week start day).
  week,

  /// Current calendar month.
  month,

  /// Current 3-month quarter.
  quarter,

  /// Current financial year (respecting FY start month, default Apr–Mar).
  financialYear,

  /// User-defined custom start and end dates.
  custom,
}

/// Date range and Indian Financial Year helpers.
class DateFormatter {
  const DateFormatter._();

  static final DateFormat _shortDate = DateFormat('d MMM');
  static final DateFormat _fullDate = DateFormat('d MMM yyyy');
  static final DateFormat _timeOnly = DateFormat('h:mm a');
  static final DateFormat _dayHeader = DateFormat('EEE, d MMM yyyy');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');

  /// Formats a [DateTime] as `12 Nov`.
  static String shortDate(DateTime date) => _shortDate.format(date);

  /// Formats a [DateTime] as `12 Nov 2026`.
  static String fullDate(DateTime date) => _fullDate.format(date);

  /// Formats a [DateTime] as `10:46 PM`.
  static String timeOnly(DateTime date) => _timeOnly.format(date);

  /// Formats a [DateTime] as `Thu, 12 Nov 2026`.
  static String dayHeader(DateTime date) => _dayHeader.format(date);

  /// Formats a [DateTime] as `Nov 2026`.
  static String monthYear(DateTime date) => _monthYear.format(date);

  /// Resolves a start/end [DateTimeRange] for a [SpendingPeriod].
  static ({DateTime start, DateTime end}) resolvePeriod(
    SpendingPeriod period, {
    DateTime? now,
    int weekStartDay = DateTime.monday,
    int fyStartMonth = 4,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);

    switch (period) {
      case SpendingPeriod.today:
        return (start: todayStart, end: todayEnd);
      case SpendingPeriod.week:
        final diff = (ref.weekday - weekStartDay + 7) % 7;
        final start = todayStart.subtract(Duration(days: diff));
        return (start: start, end: todayEnd);
      case SpendingPeriod.month:
        final start = DateTime(ref.year, ref.month);
        return (start: start, end: todayEnd);
      case SpendingPeriod.quarter:
        final qMonth = ((ref.month - 1) ~/ 3) * 3 + 1;
        final start = DateTime(ref.year, qMonth);
        return (start: start, end: todayEnd);
      case SpendingPeriod.financialYear:
        final fyYear = ref.month >= fyStartMonth ? ref.year : ref.year - 1;
        final start = DateTime(fyYear, fyStartMonth);
        return (start: start, end: todayEnd);
      case SpendingPeriod.custom:
        final s = customStart ?? todayStart.subtract(const Duration(days: 30));
        final e = customEnd ?? todayEnd;
        return (
          start: DateTime(s.year, s.month, s.day),
          end: DateTime(e.year, e.month, e.day, 23, 59, 59, 999),
        );
    }
  }

  /// Resolves the immediately preceding comparison window of matching length.
  static ({DateTime start, DateTime end}) previousPeriod({
    required DateTime start,
    required DateTime end,
  }) {
    final span = end.difference(start);
    final prevEnd = start.subtract(const Duration(milliseconds: 1));
    final prevStart = prevEnd.subtract(span);
    return (start: prevStart, end: prevEnd);
  }
}
