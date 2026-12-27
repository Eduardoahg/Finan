import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/optional_time_field.dart';
import '../../../l10n/l10n.dart';
import '../domain/notice_policy.dart';
import '../domain/recurring_rule.dart';

enum RecurringEndKind { never, onDate, afterCount }

/// Frequency, interval, month day, start, end and mode inputs of a rule.
/// Holds no state: the form owns values and controllers.
class RecurringScheduleFields extends StatelessWidget {
  const RecurringScheduleFields({
    super.key,
    required this.frequency,
    required this.onFrequency,
    required this.interval,
    required this.monthDay,
    required this.lastDay,
    required this.onLastDay,
    required this.start,
    required this.onStart,
    required this.startLocked,
    required this.noticeMinute,
    required this.onNoticeMinute,
    required this.noticesLate,
    required this.endKind,
    required this.onEndKind,
    required this.endDate,
    required this.onEndDate,
    required this.count,
    required this.mode,
    required this.onMode,
    required this.errors,
  });

  final RecurrenceFrequency frequency;
  final ValueChanged<RecurrenceFrequency> onFrequency;
  final TextEditingController interval;
  final TextEditingController monthDay;
  final bool lastDay;
  final ValueChanged<bool> onLastDay;
  final DateTime start;
  final ValueChanged<DateTime> onStart;

  /// "Hacer recurrente": the start is the original transaction's date.
  final bool startLocked;

  /// Optional time of the notice, in minutes since midnight.
  final int? noticeMinute;
  final ValueChanged<int?> onNoticeMinute;

  /// The system may delay the notices of this device.
  final bool noticesLate;
  final RecurringEndKind endKind;
  final ValueChanged<RecurringEndKind> onEndKind;
  final DateTime endDate;
  final ValueChanged<DateTime> onEndDate;
  final TextEditingController count;
  final RecurringMode mode;
  final ValueChanged<RecurringMode> onMode;
  final Map<String, String> errors;

  static final _digits = FilteringTextInputFormatter.digitsOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final defaultTime = OptionalTimeField.format(context, NoticePolicy.noticeHour * 60);
    final hasDay =
        frequency == RecurrenceFrequency.monthly || frequency == RecurrenceFrequency.yearly;
    final unit = switch (frequency) {
      RecurrenceFrequency.daily => l10n.recurringUnitDays,
      RecurrenceFrequency.weekly => l10n.recurringUnitWeeks,
      RecurrenceFrequency.monthly => l10n.recurringUnitMonths,
      RecurrenceFrequency.yearly => l10n.recurringUnitYears,
    };
    final frequencyLabels = {
      RecurrenceFrequency.daily: l10n.recurringFrequencyDaily,
      RecurrenceFrequency.weekly: l10n.recurringFrequencyWeekly,
      RecurrenceFrequency.monthly: l10n.recurringFrequencyMonthly,
      RecurrenceFrequency.yearly: l10n.recurringFrequencyYearly,
    };
    final endLabels = {
      RecurringEndKind.never: l10n.recurringEndNever,
      RecurringEndKind.onDate: l10n.recurringEndOnDate,
      RecurringEndKind.afterCount: l10n.recurringEndAfterCount,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.recurringSectionSchedule, style: text.titleSmall),
        formGap,
        DropdownButtonFormField<RecurrenceFrequency>(
          initialValue: frequency,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.recurringFieldFrequency),
          items: [
            for (final f in RecurrenceFrequency.values)
              DropdownMenuItem(value: f, child: Text(frequencyLabels[f]!)),
          ],
          onChanged: (f) => f == null ? null : onFrequency(f),
        ),
        formGap,
        TextField(
          controller: interval,
          keyboardType: TextInputType.number,
          inputFormatters: [_digits, LengthLimitingTextInputFormatter(3)],
          decoration: InputDecoration(
            labelText: l10n.recurringFieldInterval,
            suffixText: unit,
            errorText: errors['interval'],
          ),
        ),
        if (hasDay) ...[
          formGap,
          TextField(
            controller: monthDay,
            enabled: !lastDay,
            keyboardType: TextInputType.number,
            inputFormatters: [_digits, LengthLimitingTextInputFormatter(2)],
            decoration: InputDecoration(
              labelText: l10n.recurringFieldMonthDay,
              helperText: l10n.recurringMonthDayHelper,
              errorText: errors['byMonthDay'],
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.recurringLastDay),
            value: lastDay,
            onChanged: onLastDay,
          ),
        ],
        formGap,
        IgnorePointer(
          ignoring: startLocked,
          child: DateField(label: l10n.recurringFieldStart, value: start, onChanged: onStart),
        ),
        if (startLocked) ...[
          const SizedBox(height: Insets.xs),
          Text(l10n.recurringStartFromTransaction, style: text.bodySmall),
        ],
        formGap,
        OptionalTimeField(
          label: l10n.recurringFieldNoticeTime,
          clearTooltip: l10n.recurringNoticeTimeClear,
          helperText: noticesLate
              ? l10n.recurringNoticeTimeLateHelper(defaultTime)
              : l10n.recurringNoticeTimeHelper(defaultTime),
          value: noticeMinute,
          errorText: errors['noticeTime'],
          onChanged: onNoticeMinute,
        ),
        formGap,
        DropdownButtonFormField<RecurringEndKind>(
          initialValue: endKind,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.recurringFieldEnd),
          items: [
            for (final k in RecurringEndKind.values)
              DropdownMenuItem(value: k, child: Text(endLabels[k]!)),
          ],
          onChanged: (k) => k == null ? null : onEndKind(k),
        ),
        if (endKind == RecurringEndKind.onDate) ...[
          formGap,
          DateField(
            label: l10n.recurringFieldEndDate,
            value: endDate,
            errorText: errors['endOn'],
            onChanged: onEndDate,
          ),
        ],
        if (endKind == RecurringEndKind.afterCount) ...[
          formGap,
          TextField(
            controller: count,
            keyboardType: TextInputType.number,
            inputFormatters: [_digits, LengthLimitingTextInputFormatter(4)],
            decoration: InputDecoration(
              labelText: l10n.recurringFieldEndCount,
              errorText: errors['maxOccurrences'],
            ),
          ),
        ],
        const SizedBox(height: Insets.xl),
        Text(l10n.recurringSectionMode, style: text.titleSmall),
        const SizedBox(height: Insets.sm),
        SegmentedButton<RecurringMode>(
          segments: [
            ButtonSegment(
              value: RecurringMode.autoPost,
              label: Text(l10n.recurringModeAutoOption),
              icon: const Icon(Icons.bolt_outlined),
            ),
            ButtonSegment(
              value: RecurringMode.ask,
              label: Text(l10n.recurringModeAskOption),
              icon: const Icon(Icons.touch_app_outlined),
            ),
          ],
          selected: {mode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => onMode(s.first),
        ),
      ],
    );
  }
}
