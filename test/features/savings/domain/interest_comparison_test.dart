import 'package:finan_app/features/savings/domain/interest_comparison.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/domain/savings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

RateSchedule _rates(String from, int bp) =>
    RateSchedule([SavingsRate(id: 'r', accountId: 'a', rateBp: bp, effectiveOn: from)]);

const _monthly = InterestTerms(compounding: Compounding.monthly, kind: SavingsKind.demand);

void main() {
  group('InterestComparison.lastMonths', () {
    test('six months from the opening: every estimate is positive, oldest first', () {
      final from = InterestComparison.fromDate(today: '2026-12-10', months: 6);
      expect(from, '2026-07-01');
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {'2026-08': 4321},
        ),
        rates: _rates('2026-01-01', 600),
        terms: _monthly,
        today: '2026-12-10',
      );
      expect(rows.map((r) => r.month), [
        '2026-07',
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
        '2026-12',
      ]);
      expect(rows.every((r) => r.estimatedNetMinor > 0), isTrue);
      expect(rows[1].realMinor, 4321);
      expect(rows[0].realMinor, 0);
    });

    test('hand-checked July: 1 000 000 at 6 % over 31 days, 360 base, 10 % ISR', () {
      // gross = 1_000_000 * 600 * 31 / (10_000 * 360) = 5166.67 -> 5167;
      // withholding = 516.7 -> 517; net 4650.
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {},
        ),
        rates: _rates('2026-01-01', 600),
        terms: _monthly,
        today: '2026-12-10',
      );
      expect(rows.first.estimatedNetMinor, 4650);
    });

    test('current month is estimated up to today, without a close', () {
      // 10 days of December: 1_000_000 * 600 * 10 / 3_600_000 = 1666.67 -> 1667,
      // withholding 166.7 -> 167, net 1500.
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {},
        ),
        rates: _rates('2026-01-01', 600),
        terms: _monthly,
        today: '2026-12-10',
      );
      expect(rows.last.month, '2026-12');
      expect(rows.last.estimatedNetMinor, 1500);
    });

    test('balance changes inside the window move the estimate', () {
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 0,
          changes: [(date: '2026-09-15', deltaMinor: 1000000)],
          realInterestByMonth: {},
        ),
        rates: _rates('2026-01-01', 600),
        terms: _monthly,
        today: '2026-12-10',
      );
      expect(rows[0].estimatedNetMinor, 0);
      expect(rows[1].estimatedNetMinor, 0);
      expect(rows[2].estimatedNetMinor, greaterThan(0));
      expect(rows[3].estimatedNetMinor, greaterThan(rows[2].estimatedNetMinor));
    });

    test('no rate yet means zero estimate', () {
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {},
        ),
        rates: _rates('2027-01-01', 600),
        terms: _monthly,
        today: '2026-12-10',
        months: 3,
      );
      expect(rows, hasLength(3));
      expect(rows.every((r) => r.estimatedNetMinor == 0), isTrue);
    });

    test('certificate accrues only from its start date', () {
      final rows = InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {},
        ),
        rates: _rates('2026-01-01', 600),
        terms: const InterestTerms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2027-10-15',
        ),
        startOn: '2026-10-16',
        today: '2026-12-10',
      );
      expect(rows[0].estimatedNetMinor, 0); // Jul
      expect(rows[2].estimatedNetMinor, 0); // Sep
      expect(rows[3].estimatedNetMinor, greaterThan(0)); // Oct 16-31
      expect(rows[3].estimatedNetMinor, lessThan(rows[4].estimatedNetMinor));
    });
  });
}
