import '../../../core/utils/dates.dart';
import 'recurring_rule.dart';

/// Pure calendar math for [RecurringSchedule]. Occurrence `n` is always
/// computed from `startOn` (never chained from the previous one) so a rule
/// on day 31 returns to day 31 after a short month.
abstract final class Schedule {
  /// The n-th (0-based) occurrence, or null once `endOn` or
  /// `maxOccurrences` is passed.
  static String? nthOccurrence(RecurringSchedule s, int n) {
    if (n < 0) return null;
    final max = s.maxOccurrences;
    if (max != null && n >= max) return null;
    final date = _compute(s, n + _shift(s));
    final end = s.endOn;
    if (end != null && date.compareTo(end) > 0) return null;
    return date;
  }

  /// First occurrence >= [date], or null if the schedule ends before.
  static String? firstOnOrAfter(RecurringSchedule s, String date) {
    var n = _estimateIndex(s, date);
    while (true) {
      final occ = nthOccurrence(s, n);
      if (occ == null) return null;
      if (occ.compareTo(date) >= 0) return occ;
      n++;
    }
  }

  /// First occurrence strictly > [date].
  static String? firstAfter(RecurringSchedule s, String date) {
    var n = _estimateIndex(s, date);
    while (true) {
      final occ = nthOccurrence(s, n);
      if (occ == null) return null;
      if (occ.compareTo(date) > 0) return occ;
      n++;
    }
  }

  /// Occurrences in `[max(from, startingAt), to]`, inclusive, at most [limit].
  /// `maxOccurrences` is absolute (counted from `startOn`).
  static List<String> between(
    RecurringSchedule s, {
    required String from,
    required String to,
    String? startingAt,
    int limit = 400,
  }) {
    final lower = (startingAt != null && startingAt.compareTo(from) > 0)
        ? startingAt
        : from;
    final result = <String>[];
    var n = _estimateIndex(s, lower);
    while (result.length < limit) {
      final occ = nthOccurrence(s, n);
      if (occ == null || occ.compareTo(to) > 0) break;
      if (occ.compareTo(lower) >= 0) result.add(occ);
      n++;
    }
    return result;
  }

  /// Occurrences in the inclusive range `[from, from + days - 1]`.
  static int countInNextDays(
    RecurringSchedule s, {
    required String from,
    required int days,
  }) {
    if (days <= 0) return 0;
    final start = LocalDates.parse(from);
    final to = LocalDates.format(
      DateTime(start.year, start.month, start.day + days - 1),
    );
    return between(s, from: from, to: to, limit: days).length;
  }

  /// 1 when `byMonthDay` puts index 0 before `startOn`: the whole series
  /// moves one period so no occurrence precedes `startOn`.
  static int _shift(RecurringSchedule s) =>
      _compute(s, 0).compareTo(s.startOn) < 0 ? 1 : 0;

  static String _compute(RecurringSchedule s, int n) {
    final start = LocalDates.parse(s.startOn);
    final step = s.interval * n;
    switch (s.frequency) {
      case RecurrenceFrequency.daily:
        return LocalDates.format(
          DateTime(start.year, start.month, start.day + step),
        );
      case RecurrenceFrequency.weekly:
        return LocalDates.format(
          DateTime(start.year, start.month, start.day + 7 * step),
        );
      case RecurrenceFrequency.monthly:
        final total = (start.month - 1) + step;
        return _monthDate(
          start.year + total ~/ 12,
          total % 12 + 1,
          s.byMonthDay ?? start.day,
        );
      case RecurrenceFrequency.yearly:
        return _monthDate(
          start.year + step,
          start.month,
          s.byMonthDay ?? start.day,
        );
    }
  }

  /// [day] -1 or beyond the month length clamps to the last day.
  static String _monthDate(int year, int month, int day) {
    final last = DateTime(year, month + 1, 0).day;
    final d = (day == -1 || day > last) ? last : day;
    return LocalDates.format(DateTime(year, month, d));
  }

  /// A safe lower bound for the first index whose date may be >= [date]
  /// (never overshoots, so callers scan forward from it).
  static int _estimateIndex(RecurringSchedule s, String date) {
    final start = LocalDates.parse(s.startOn);
    final target = LocalDates.parse(date);
    final int units;
    switch (s.frequency) {
      case RecurrenceFrequency.daily:
      case RecurrenceFrequency.weekly:
        final days = DateTime.utc(target.year, target.month, target.day)
            .difference(DateTime.utc(start.year, start.month, start.day))
            .inDays;
        final per = s.frequency == RecurrenceFrequency.daily
            ? s.interval
            : 7 * s.interval;
        units = days ~/ per;
      case RecurrenceFrequency.monthly:
        final months =
            (target.year - start.year) * 12 + target.month - start.month;
        units = months ~/ s.interval;
      case RecurrenceFrequency.yearly:
        units = (target.year - start.year) ~/ s.interval;
    }
    final n = units - 1 - _shift(s);
    return n < 0 ? 0 : n;
  }
}
