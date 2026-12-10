import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/recurring/domain/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

RecurringSchedule _s(
  RecurrenceFrequency f,
  String start, {
  int interval = 1,
  int? byMonthDay,
  String? endOn,
  int? max,
}) =>
    RecurringSchedule(
      frequency: f,
      interval: interval,
      byMonthDay: byMonthDay,
      startOn: start,
      endOn: endOn,
      maxOccurrences: max,
    );

List<String?> _nth(RecurringSchedule s, int count) =>
    [for (var i = 0; i < count; i++) Schedule.nthOccurrence(s, i)];

void main() {
  group('nthOccurrence', () {
    test('monthly day 31 does not stick to 28', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-31');
      expect(_nth(s, 4), ['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
    });

    test('monthly -1 is last day (leap year)', () {
      final s = _s(RecurrenceFrequency.monthly, '2028-01-10', byMonthDay: -1);
      expect(_nth(s, 3), ['2028-01-31', '2028-02-29', '2028-03-31']);
    });

    test('monthly crosses year boundary with interval', () {
      final s = _s(RecurrenceFrequency.monthly, '2026-11-15', interval: 2);
      expect(_nth(s, 3), ['2026-11-15', '2027-01-15', '2027-03-15']);
    });

    test('yearly 29-feb falls back to 28-feb', () {
      final s = _s(RecurrenceFrequency.yearly, '2028-02-29');
      expect(Schedule.nthOccurrence(s, 1), '2029-02-28');
      expect(Schedule.nthOccurrence(s, 4), '2032-02-29');
    });

    test('yearly byMonthDay uses start month', () {
      final s = _s(RecurrenceFrequency.yearly, '2026-02-10', byMonthDay: -1);
      expect(_nth(s, 3), ['2026-02-28', '2027-02-28', '2028-02-29']);
      final t = _s(RecurrenceFrequency.yearly, '2026-04-10', byMonthDay: 31);
      expect(Schedule.nthOccurrence(t, 0), '2026-04-30');
    });

    test('biweekly', () {
      final s = _s(RecurrenceFrequency.weekly, '2026-12-10', interval: 2);
      expect(_nth(s, 3), ['2026-12-10', '2026-12-24', '2027-01-07']);
    });

    test('daily', () {
      final s = _s(RecurrenceFrequency.daily, '2026-12-30', interval: 3);
      expect(_nth(s, 2), ['2026-12-30', '2027-01-02']);
    });

    test('endOn is inclusive', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-10', endOn: '2027-03-10');
      expect(Schedule.nthOccurrence(s, 2), '2027-03-10');
      expect(Schedule.nthOccurrence(s, 3), isNull);
    });

    test('maxOccurrences 3 stops at index 3', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-10', max: 3);
      expect(Schedule.nthOccurrence(s, 2), '2027-03-10');
      expect(Schedule.nthOccurrence(s, 3), isNull);
    });
  });

  group('byMonthDay before startOn day', () {
    test('monthly shifts series one period', () {
      final s = _s(RecurrenceFrequency.monthly, '2028-01-20', byMonthDay: 5);
      expect(_nth(s, 3), ['2028-02-05', '2028-03-05', '2028-04-05']);
      expect(Schedule.firstOnOrAfter(s, '2020-01-01'), '2028-02-05');
    });

    test('yearly shifts series one period', () {
      final s = _s(RecurrenceFrequency.yearly, '2026-02-10', byMonthDay: 5);
      expect(_nth(s, 3), ['2027-02-05', '2028-02-05', '2029-02-05']);
    });

    test('maxOccurrences counts from shifted occurrence 0', () {
      final s =
          _s(RecurrenceFrequency.monthly, '2028-01-20', byMonthDay: 5, max: 2);
      expect(Schedule.between(s, from: '2028-01-01', to: '2029-01-01'),
          ['2028-02-05', '2028-03-05']);
    });
  });

  group('long gap', () {
    test('monthly from 2015-01-31 reaches 2027-02-28', () {
      final s = _s(RecurrenceFrequency.monthly, '2015-01-31');
      expect(Schedule.firstAfter(s, '2027-02-27'), '2027-02-28');
      expect(Schedule.nthOccurrence(s, 145), '2027-02-28');
    });
  });

  group('firstOnOrAfter / firstAfter', () {
    final m31 = _s(RecurrenceFrequency.monthly, '2027-01-31');

    test('firstAfter 2027-02-28 is 2027-03-31', () {
      expect(Schedule.firstAfter(m31, '2027-02-28'), '2027-03-31');
    });

    test('firstOnOrAfter includes the date and handles before start', () {
      expect(Schedule.firstOnOrAfter(m31, '2027-02-28'), '2027-02-28');
      expect(Schedule.firstOnOrAfter(m31, '2020-01-01'), '2027-01-31');
    });

    test('null past end', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-10', max: 2);
      expect(Schedule.firstOnOrAfter(s, '2027-02-11'), isNull);
    });

    test('daily far in the future is exact', () {
      final s = _s(RecurrenceFrequency.daily, '2020-01-01', interval: 7);
      expect(Schedule.firstOnOrAfter(s, '2026-12-10'), '2026-12-16');
    });
  });

  group('between', () {
    test('inclusive range', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-31');
      expect(Schedule.between(s, from: '2027-01-31', to: '2027-04-30'),
          ['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
    });

    test('respects startingAt', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-31');
      expect(
        Schedule.between(s,
            from: '2027-01-01', to: '2027-04-30', startingAt: '2027-03-31'),
        ['2027-03-31', '2027-04-30'],
      );
    });

    test('maxOccurrences is absolute', () {
      final s = _s(RecurrenceFrequency.monthly, '2027-01-10', max: 3);
      expect(
        Schedule.between(s,
            from: '2027-01-01', to: '2028-01-01', startingAt: '2027-02-10'),
        ['2027-02-10', '2027-03-10'],
      );
    });

    test('limit caps result', () {
      final s = _s(RecurrenceFrequency.daily, '2027-01-01');
      expect(
        Schedule.between(s, from: '2027-01-01', to: '2027-12-31', limit: 5)
            .length,
        5,
      );
    });
  });

  group('countInNextDays', () {
    test('monthly 365 days = 12', () {
      final s = _s(RecurrenceFrequency.monthly, '2026-12-10');
      expect(Schedule.countInNextDays(s, from: '2026-12-10', days: 365), 12);
    });

    test('weekly 365 days = 53', () {
      final s = _s(RecurrenceFrequency.weekly, '2026-12-10');
      expect(Schedule.countInNextDays(s, from: '2026-12-10', days: 365), 53);
    });

    test('daily 365 = 365 and days 0 = 0', () {
      final s = _s(RecurrenceFrequency.daily, '2026-12-10');
      expect(Schedule.countInNextDays(s, from: '2026-12-10', days: 365), 365);
      expect(Schedule.countInNextDays(s, from: '2026-12-10', days: 0), 0);
    });
  });
}
