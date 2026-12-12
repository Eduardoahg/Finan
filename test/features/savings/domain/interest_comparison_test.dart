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

    test('auto-renew certificate keeps earning after its first maturity', () {
      // Starts 2026-07-16, 2-month term: matures 2026-09-16, renews to 11-16, 2027-01-16.
      AccountActivity activity() =>
          const AccountActivity(openingBalanceMinor: 1000000, changes: [], realInterestByMonth: {});
      List<ComparisonRow> run({int? renew}) => InterestComparison.lastMonths(
        activity: activity(),
        rates: _rates('2026-01-01', 600),
        terms: InterestTerms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2026-09-16',
          renewTermMonths: renew,
        ),
        startOn: '2026-07-16',
        today: '2026-12-10',
      );
      final plain = run();
      final renewed = run(renew: 2);
      expect(plain[4].estimatedNetMinor, 0); // Nov
      expect(plain[5].estimatedNetMinor, 0); // Dec
      expect(renewed[4].estimatedNetMinor, greaterThan(0));
      expect(renewed[5].estimatedNetMinor, greaterThan(0));
      // Months inside the first term are identical.
      expect(renewed[1].estimatedNetMinor, plain[1].estimatedNetMinor);
      // November has two closes: the renewed term ends 11-15 (15 days: 2500
      // gross, net 2250) and the next one starts 11-16 and closes on 11-30
      // (15 days: 2500 gross, net 2250). Total net 4500.
      expect(renewed[4].estimatedNetMinor, 4500);
    });

    test('reinvest auto-renew compares on the real balance, without compounding', () {
      // The comparison runs with capitalize: false by design: the recorded
      // balance already holds whatever the bank credited, so reinvesting the
      // first term's interest (07-16..09-15: 10 333 gross, 9 300 net) must not
      // raise the estimate of the renewed terms.
      List<ComparisonRow> run({required bool reinvest}) => InterestComparison.lastMonths(
        activity: const AccountActivity(
          openingBalanceMinor: 1000000,
          changes: [],
          realInterestByMonth: {},
        ),
        rates: _rates('2026-01-01', 600),
        terms: InterestTerms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2026-09-16',
          renewTermMonths: 2,
          reinvest: reinvest,
        ),
        startOn: '2026-07-16',
        today: '2026-12-10',
      );
      final reinvested = run(reinvest: true);
      final paidOut = run(reinvest: false);
      expect(reinvested.map((r) => r.estimatedNetMinor), paidOut.map((r) => r.estimatedNetMinor));
      // Oct: 31 days on 1 000 000 -> 5167 gross, 517 ISR, 4650 net.
      expect(reinvested[3].estimatedNetMinor, 4650);
      // Nov: two 15-day closes of 2250 net each.
      expect(reinvested[4].estimatedNetMinor, 4500);
      // Dec 1-10: 1667 gross, 167 ISR, 1500 net.
      expect(reinvested[5].estimatedNetMinor, 1500);
    });

    test('auto-renew project keeps accruing past the first maturity', () {
      List<ProjectionRow> project(int? renew) => InterestEngine.project(
        balanceMinor: 1000000,
        today: '2026-12-10',
        horizonsMonths: const [24],
        rateBp: 600,
        terms: InterestTerms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2027-01-10',
          renewTermMonths: renew,
        ),
      );
      final plain = project(null).single; // 24 months: second term closed on 2028-01-09
      final renewed = project(12).single;
      expect(renewed.interestNetMinor, greaterThan(plain.interestNetMinor));
      expect(renewed.balanceMinor, greaterThan(plain.balanceMinor));
    });
  });
}
