import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/goals/domain/goal_pace.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

Goal _goal({
  int target = 3640000,
  int progress = 0,
  String startOn = '2027-01-01',
  String? deadline = '2027-12-31',
  GoalStatus status = GoalStatus.active,
}) => Goal(
  id: 'g',
  name: 'Meta',
  targetMinor: target,
  currencyCode: 'DOP',
  accountId: 'a',
  startOn: startOn,
  deadline: deadline,
  status: status,
  colorToken: 'slate',
  progressMinor: progress,
);

GoalContribution _c(int amount, String on) => GoalContribution(
  id: on + amount.toString(),
  goalId: 'g',
  kind: amount > 0 ? ContributionKind.assign : ContributionKind.release,
  amountMinor: amount,
  occurredOn: on,
);

const _terms = InterestTerms(compounding: Compounding.monthly, kind: SavingsKind.demand);

void main() {
  group('monthsBetween', () {
    test('counts whole calendar months', () {
      expect(GoalPace.monthsBetween('2027-01-10', '2027-07-15'), 6);
      expect(GoalPace.monthsBetween('2027-01-10', '2027-02-05'), 0);
      expect(GoalPace.monthsBetween('2027-01-10', '2028-01-10'), 12);
    });
  });

  group('suggestedMonthly', () {
    test('divides the missing amount over the months left', () {
      expect(
        GoalPace.suggestedMonthly(
          targetMinor: 12000000,
          progressMinor: 3000000,
          today: '2027-01-10',
          deadline: '2027-07-15',
        ),
        1500000,
      );
    });

    test('rounds up to the minor unit', () {
      expect(
        GoalPace.suggestedMonthly(
          targetMinor: 10000001,
          progressMinor: 0,
          today: '2027-01-10',
          deadline: '2027-04-10',
        ),
        3333334,
      );
    });

    test('less than a month left asks for everything missing', () {
      expect(
        GoalPace.suggestedMonthly(
          targetMinor: 1000,
          progressMinor: 400,
          today: '2027-01-10',
          deadline: '2027-01-25',
        ),
        600,
      );
    });

    test('null when reached or deadline passed', () {
      expect(
        GoalPace.suggestedMonthly(
          targetMinor: 1000,
          progressMinor: 1000,
          today: '2027-01-10',
          deadline: '2027-06-10',
        ),
        isNull,
      );
      expect(
        GoalPace.suggestedMonthly(
          targetMinor: 1000,
          progressMinor: 0,
          today: '2027-01-10',
          deadline: '2027-01-09',
        ),
        isNull,
      );
    });
  });

  group('behind', () {
    test('expected pace is linear in days', () {
      expect(GoalPace.expectedByToday(_goal(), '2027-07-02'), 1820000);
      expect(GoalPace.expectedByToday(_goal(deadline: null), '2027-07-02'), isNull);
    });

    test('below expected is behind, at expected is not', () {
      expect(GoalPace.isBehind(_goal(progress: 1819999), '2027-07-02'), isTrue);
      expect(GoalPace.isBehind(_goal(progress: 1820000), '2027-07-02'), isFalse);
    });

    test('never behind when achieved, archived, without deadline or on day one', () {
      expect(GoalPace.isBehind(_goal(status: GoalStatus.achieved), '2027-07-02'), isFalse);
      expect(GoalPace.isBehind(_goal(status: GoalStatus.archived), '2027-07-02'), isFalse);
      expect(GoalPace.isBehind(_goal(deadline: null), '2027-07-02'), isFalse);
      expect(GoalPace.isBehind(_goal(), '2027-01-01'), isFalse);
    });

    test('past deadline is its own state', () {
      final g = _goal(progress: 10);
      expect(GoalPace.isPastDeadline(g, '2028-01-01'), isTrue);
      expect(GoalPace.isBehind(g, '2028-01-01'), isFalse);
      expect(GoalPace.isPastDeadline(g, '2027-12-31'), isFalse);
      expect(GoalPace.isPastDeadline(_goal(status: GoalStatus.achieved), '2028-01-01'), isFalse);
      expect(GoalPace.isPastDeadline(_goal(deadline: null), '2028-01-01'), isFalse);
    });
  });

  group('averageMonthly', () {
    test('nets the last 3 months over 3, half-even', () {
      final list = [
        _c(100, '2027-05-02'), // inside
        _c(-40, '2027-06-01'), // inside, negative
        _c(500, '2027-03-31'), // inside: first day after the lower bound
        _c(7, '2027-06-30'), // inside: upper bound is today, inclusive
        _c(1000, '2027-03-30'), // exactly today - 3 months: excluded
      ];
      // today 2027-06-30 -> window (2027-03-30, 2027-06-30].
      expect(GoalPace.averageMonthly(list, '2027-06-30'), 189); // 567/3
      expect(
        GoalPace.averageMonthly([_c(100, '2027-06-01'), _c(50, '2027-06-02')], '2027-06-30'),
        50,
      );
      // 5/3 = 1.67 -> 2; 2.5 -> 2 (even); 3.5 -> 4
      expect(GoalPace.averageMonthly([_c(5, '2027-06-01')], '2027-06-30'), 2);
      expect(GoalPace.averageMonthly([_c(1, '2027-06-01'), _c(-1, '2027-06-02')], '2027-06-30'), 0);
    });

    test('ignores future and old rows', () {
      expect(
        GoalPace.averageMonthly([_c(900, '2027-07-01'), _c(900, '2026-01-01')], '2027-06-30'),
        0,
      );
    });
  });

  group('reachDate', () {
    test('ceil months at the monthly rate', () {
      expect(
        GoalPace.reachDate(remainingMinor: 1000, monthlyMinor: 300, today: '2027-01-31'),
        '2027-05-31',
      );
      expect(
        GoalPace.reachDate(remainingMinor: 0, monthlyMinor: 0, today: '2027-01-31'),
        '2027-01-31',
      );
      expect(GoalPace.reachDate(remainingMinor: 10, monthlyMinor: 0, today: '2027-01-31'), isNull);
      expect(GoalPace.reachDate(remainingMinor: 601, monthlyMinor: 1, today: '2027-01-31'), isNull);
      expect(
        GoalPace.reachDate(remainingMinor: 600, monthlyMinor: 1, today: '2027-01-31'),
        '2077-01-31',
      );
    });

    test('with zero rate matches reachDate', () {
      for (final (remaining, monthly) in [(1000, 300), (5000, 1000), (7, 7), (100, 1)]) {
        for (final today in ['2027-01-10', '2027-01-31', '2027-08-31']) {
          expect(
            GoalPace.reachDateWithInterest(
              progressMinor: 0,
              targetMinor: remaining,
              monthlyMinor: monthly,
              today: today,
              rateBp: 0,
              terms: _terms,
            ),
            GoalPace.reachDate(remainingMinor: remaining, monthlyMinor: monthly, today: today),
          );
        }
      }
    });

    test('interest makes it earlier than without', () {
      final plain = GoalPace.reachDate(
        remainingMinor: 1000000,
        monthlyMinor: 50000,
        today: '2027-01-10',
      );
      final withInterest = GoalPace.reachDateWithInterest(
        progressMinor: 0,
        targetMinor: 1000000,
        monthlyMinor: 50000,
        today: '2027-01-10',
        rateBp: 1200,
        terms: _terms,
      );
      expect(plain, '2028-09-10'); // 20 months
      expect(withInterest, '2028-08-10'); // 19 months
      expect(withInterest!.compareTo(plain!) < 0, isTrue);
    });

    test('600-month cutoff', () {
      String? reach(int target, int monthly, int rate) => GoalPace.reachDateWithInterest(
        progressMinor: 0,
        targetMinor: target,
        monthlyMinor: monthly,
        today: '2027-01-10',
        rateBp: rate,
        terms: _terms,
      );
      expect(reach(600, 1, 0), '2077-01-10');
      expect(reach(601, 1, 0), isNull);
      // No contribution: interest alone on a zero balance never grows.
      expect(reach(1000, 0, 1200), isNull);
    });

    test('with a starting balance and no contribution interest alone reaches it', () {
      final date = GoalPace.reachDateWithInterest(
        progressMinor: 100000,
        targetMinor: 110000,
        monthlyMinor: 0,
        today: '2027-01-10',
        rateBp: 1200,
        terms: _terms,
      );
      // 12 % monthly, 360 base, 10 % ISR, net closes capitalized:
      // Jan 11-31 +630 (100 630), Feb +845, Mar +944, Apr +922, May +961,
      // Jun +939, Jul +978, Aug +988, Sep +965, Oct +1006 (109 178),
      // Nov +983 -> 110 161 on 11-30 >= 110 000: month 11 = 2027-12-10.
      expect(date, '2027-12-10');
    });

    test('null past 600 months, today when already there', () {
      expect(
        GoalPace.reachDateWithInterest(
          progressMinor: 0,
          targetMinor: 1000,
          monthlyMinor: 0,
          today: '2027-01-10',
          rateBp: 0,
          terms: _terms,
        ),
        isNull,
      );
      expect(
        GoalPace.reachDateWithInterest(
          progressMinor: 1000,
          targetMinor: 1000,
          monthlyMinor: 0,
          today: '2027-01-10',
          rateBp: 0,
          terms: _terms,
        ),
        '2027-01-10',
      );
    });
  });

  test('christmasDeadline', () {
    expect(GoalTemplates.christmasDeadline('2027-11-10'), '2027-12-15');
    expect(GoalTemplates.christmasDeadline('2027-11-20'), '2028-12-15');
    expect(GoalTemplates.christmasDeadline('2027-01-05'), '2027-12-15');
    expect(GoalTemplates.christmasDeadline('2027-12-31'), '2028-12-15');
    expect(GoalTemplates.christmasDeadline('2027-11-15'), '2027-12-15'); // exactly 30 days
    expect(GoalTemplates.christmasDeadline('2027-11-16'), '2028-12-15'); // 29 days
  });

  group('GoalPaceView', () {
    test('with deadline: suggested, behind and interest estimate', () {
      final g = _goal(target: 1200000, progress: 0, deadline: '2027-12-31');
      final view = GoalPaceView.of(g, const [], '2027-07-01', rateBp: 1200, terms: _terms);
      expect(view.pastDeadline, isFalse);
      expect(
        view.suggested,
        GoalPace.suggestedMonthly(
          targetMinor: 1200000,
          progressMinor: 0,
          today: '2027-07-01',
          deadline: '2027-12-31',
        ),
      );
      expect(view.behindExpected, GoalPace.expectedByToday(g, '2027-07-01'));
      expect(view.withInterest, isNotNull);
      expect(
        view.withInterest!.date,
        GoalPace.reachDateWithInterest(
          progressMinor: 0,
          targetMinor: 1200000,
          monthlyMinor: view.suggested!,
          today: '2027-07-01',
          rateBp: 1200,
          terms: _terms,
        ),
      );
    });

    test('no interest estimate without terms or rate', () {
      final g = _goal(progress: 100);
      expect(GoalPaceView.of(g, const [], '2027-02-01', rateBp: 1200).withInterest, isNull);
      expect(GoalPaceView.of(g, const [], '2027-02-01', terms: _terms).withInterest, isNull);
    });

    test('without deadline and no contributions: no data', () {
      final view = GoalPaceView.of(_goal(deadline: null), const [], '2027-02-01');
      expect(view.noData, isTrue);
      expect(view.average, isNull);
    });

    test('past deadline with average: reach date', () {
      final g = _goal(target: 1000, progress: 400, deadline: '2027-01-31');
      final view = GoalPaceView.of(g, [_c(300, '2027-02-15')], '2027-03-01');
      expect(view.pastDeadline, isTrue);
      expect(view.average, 100);
      expect(view.reachDate, '2027-09-01');
    });
  });
}
