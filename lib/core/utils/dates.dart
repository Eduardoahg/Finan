/// Helpers for the `YYYY-MM-DD` local-date strings stored in the database.
abstract final class LocalDates {
  static String format(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// [day] of [month] in [year] (month may overflow: 0 or 13), clamped to the
  /// month length (day 31 in February -> 28/29).
  static DateTime clampedDay(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  /// Parses `YYYY-MM-DD` into a local midnight [DateTime].
  static DateTime parse(String value) {
    final parts = value.split('-');
    if (parts.length != 3) throw FormatException('Invalid date', value);
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', //
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static const _monthsLong = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', //
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  /// "10 dic 2026"
  static String short(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';

  /// "Diciembre 2026"
  static String monthYear(DateTime date) => '${_monthsLong[date.month - 1]} ${date.year}';

  /// Calendar days from [from] to [to]. In UTC: across a clock change a local
  /// day lasts 23 hours, which would count as none.
  static int daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// "Hoy", "Ayer" or a short date.
  static String relative(DateTime date, DateTime now) {
    final diff = daysBetween(date, now);
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return short(date);
  }
}
