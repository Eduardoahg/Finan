import 'package:material_ui/material_ui.dart';

import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/recurring_rule.dart';

/// Human text for a schedule, e.g. "cada mes, día 5".
class ScheduleLabel extends StatelessWidget {
  const ScheduleLabel(this.schedule, {super.key, this.style});

  final RecurringSchedule schedule;
  final TextStyle? style;

  /// Plain-text form, for use outside a widget tree.
  static String text(AppLocalizations l10n, RecurringSchedule s) {
    final n = s.interval;
    final one = n == 1;
    final start = LocalDates.parse(s.startOn);
    final day = s.byMonthDay ?? start.day;
    final last = day == -1;
    switch (s.frequency) {
      case RecurrenceFrequency.daily:
        return one ? l10n.scheduleEveryDay : l10n.scheduleEveryNDays(n);
      case RecurrenceFrequency.weekly:
        return one ? l10n.scheduleEveryWeek : l10n.scheduleEveryNWeeks(n);
      case RecurrenceFrequency.monthly:
        if (last) {
          return one ? l10n.scheduleEveryMonthLast : l10n.scheduleEveryNMonthsLast(n);
        }
        return one
            ? l10n.scheduleEveryMonthDay(day.toString())
            : l10n.scheduleEveryNMonthsDay(day.toString(), n);
      case RecurrenceFrequency.yearly:
        // Month name only: "5 mar 2026" -> "mar".
        final month = LocalDates.short(DateTime(2000, start.month)).split(' ')[1];
        if (last) {
          return one ? l10n.scheduleEveryYearLast(month) : l10n.scheduleEveryNYearsLast(month, n);
        }
        final date = '$day $month';
        return one ? l10n.scheduleEveryYearOn(date) : l10n.scheduleEveryNYearsOn(date, n);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Text(text(context.l10n, schedule), style: style ?? Theme.of(context).textTheme.bodySmall);
}
