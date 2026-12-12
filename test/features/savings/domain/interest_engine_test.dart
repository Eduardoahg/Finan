import 'package:finan_app/core/money/money.dart' show kMaxAbsMinor;
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

// Hand-computed values. Daily accrual: acc += balance * rateBp; at a close
// gross = halfEven(acc / (10 000 * dayCount)).
// RD$1 000 000 = 100 000 000 minor.
const _million = 100000000;

SavingsRate _rate(int bp, String from) =>
    SavingsRate(id: 'r$from', accountId: 'a1', rateBp: bp, effectiveOn: from);

RateSchedule _flat(int bp) => RateSchedule([_rate(bp, '2000-01-01')]);

InterestTerms _terms({
  Compounding compounding = Compounding.monthly,
  int dayCount = 360,
  int withholdingBp = 1000,
  SavingsKind kind = SavingsKind.demand,
  String? maturityOn,
}) => InterestTerms(
  compounding: compounding,
  dayCount: dayCount,
  withholdingBp: withholdingBp,
  kind: kind,
  maturityOn: maturityOn,
);

void main() {
  group('RateSchedule', () {
    final schedule = RateSchedule([_rate(1200, '2027-01-16'), _rate(600, '2027-01-01')]);

    test('is 0 before the first effective date', () {
      expect(schedule.rateOn('2026-12-31'), 0);
      expect(RateSchedule(const []).rateOn('2027-01-01'), 0);
    });

    test('uses the row with the latest effectiveOn <= date', () {
      expect(schedule.rateOn('2027-01-01'), 600);
      expect(schedule.rateOn('2027-01-15'), 600);
      expect(schedule.rateOn('2027-01-16'), 1200);
      expect(schedule.rateOn('2030-06-01'), 1200);
    });
  });

  group('InterestTerms.of', () {
    test('copies the profile settings', () {
      const profile = SavingsProfile(
        id: 'p1',
        accountId: 'a1',
        institution: SavingsInstitution.bank,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        dayCount: 365,
        withholdingBp: 500,
        maturityOn: '2027-07-01',
      );
      final t = InterestTerms.of(profile);
      expect(t.compounding, Compounding.atMaturity);
      expect(t.dayCount, 365);
      expect(t.withholdingBp, 500);
      expect(t.kind, SavingsKind.certificate);
      expect(t.maturityOn, '2027-07-01');
    });
  });

  group('InterestEngine.run', () {
    test('January, 600 bp, base 360, monthly, withholding 10 %', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(600),
        terms: _terms(),
        capitalize: false,
      );
      expect(r.closes, [
        (date: '2027-01-31', grossMinor: 516667, withholdingMinor: 51667, netMinor: 465000),
      ]);
      expect(r.pendingGrossMinor, 0);
      expect(r.pendingNetMinor, 0);
      expect(r.endBalanceMinor, _million);
    });

    test('base 365', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(600),
        terms: _terms(dayCount: 365),
        capitalize: false,
      );
      expect(r.closes.single, (
        date: '2027-01-31',
        grossMinor: 509589,
        withholdingMinor: 50959,
        netMinor: 458630,
      ));
    });

    test('capitalizing January to March compounds monthly', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-03-31',
        rates: _flat(600),
        terms: _terms(),
        capitalize: true,
      );
      expect(r.closes, hasLength(3));
      expect(r.closes[1], (
        date: '2027-02-28',
        grossMinor: 468837,
        withholdingMinor: 46884,
        netMinor: 421953,
      ));
      expect(r.closes[2], (
        date: '2027-03-31',
        grossMinor: 521249,
        withholdingMinor: 52125,
        netMinor: 469124,
      ));
      expect(r.endBalanceMinor, 101356077);
    });

    test('without capitalizing February earns on the original balance', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-02-28',
        rates: _flat(600),
        terms: _terms(),
        capitalize: false,
      );
      // 100 000 000 * 600 * 28 / 3 600 000 = 466 666.67
      expect(r.closes[1].grossMinor, 466667);
      expect(r.endBalanceMinor, _million);
    });

    test('a rate change on 2027-01-16 applies from that day', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: RateSchedule([_rate(600, '2027-01-01'), _rate(1200, '2027-01-16')]),
        terms: _terms(),
        capitalize: false,
      );
      expect(r.closes.single.grossMinor, 783333);
    });

    test('simple interest (none) has no closes and keeps accruing', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-02-28',
        rates: _flat(600),
        terms: _terms(compounding: Compounding.none),
        capitalize: true,
      );
      expect(r.closes, isEmpty);
      expect(r.pendingGrossMinor, 983333);
      // 983 333 - halfEven(98 333.3) = 983 333 - 98 333
      expect(r.pendingNetMinor, 885000);
      expect(r.endBalanceMinor, _million);
    });

    test('quarterly closes once on 2027-03-31', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-03-31',
        rates: _flat(600),
        terms: _terms(compounding: Compounding.quarterly),
        capitalize: false,
      );
      expect(r.closes, [
        (date: '2027-03-31', grossMinor: 1500000, withholdingMinor: 150000, netMinor: 1350000),
      ]);
    });

    test('annual closes on 31 December', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-12-31',
        rates: _flat(600),
        terms: _terms(compounding: Compounding.annual),
        capitalize: true,
      );
      // 100 000 000 * 600 * 365 / 3 600 000 = 6 083 333.3
      expect(r.closes, [
        (date: '2027-12-31', grossMinor: 6083333, withholdingMinor: 608333, netMinor: 5475000),
      ]);
      expect(r.endBalanceMinor, _million + 5475000);
    });

    test('christmas closes on 15 December and does not accrue until 1 January', () {
      final r = InterestEngine.run(
        openingBalanceMinor: 1000000,
        from: '2027-12-01',
        to: '2027-12-20',
        rates: _flat(1200),
        terms: _terms(compounding: Compounding.none, withholdingBp: 0, kind: SavingsKind.christmas),
        capitalize: true,
      );
      expect(r.closes, [
        (date: '2027-12-15', grossMinor: 5000, withholdingMinor: 0, netMinor: 5000),
      ]);
      // Spec: the cycle runs 1 Jan..15 Dec and the new one starts 1 Jan, so
      // 16..20 Dec earn nothing (the brief's 1 667 assumed they accrue).
      expect(r.pendingGrossMinor, 0);
      expect(r.endBalanceMinor, 1000000);
    });

    test('christmas starts a new cycle on 1 January', () {
      final r = InterestEngine.run(
        openingBalanceMinor: 1000000,
        from: '2027-12-01',
        to: '2028-01-05',
        rates: _flat(1200),
        terms: _terms(compounding: Compounding.none, withholdingBp: 0, kind: SavingsKind.christmas),
        capitalize: true,
      );
      expect(r.closes, hasLength(1));
      // 1 000 000 * 1200 * 5 / 3 600 000 = 1 666.67
      expect(r.pendingGrossMinor, 1667);
    });

    test('JPY (exponent 0): 1 000 000, 10 bp, January', () {
      final r = InterestEngine.run(
        openingBalanceMinor: 1000000,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(10),
        terms: _terms(withholdingBp: 0),
        capitalize: false,
      );
      expect(r.closes.single.grossMinor, 86);
    });

    test('KWD (exponent 3) with rate 0 and a zero balance earn nothing', () {
      final zeroRate = InterestEngine.run(
        openingBalanceMinor: 1000000,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(0),
        terms: _terms(),
        capitalize: true,
      );
      expect(zeroRate.closes.single, (
        date: '2027-01-31',
        grossMinor: 0,
        withholdingMinor: 0,
        netMinor: 0,
      ));
      final zeroBalance = InterestEngine.run(
        openingBalanceMinor: 0,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(600),
        terms: _terms(),
        capitalize: true,
      );
      expect(zeroBalance.closes.single.grossMinor, 0);
      expect(zeroBalance.endBalanceMinor, 0);
    });

    test('a deposit on day 16 earns from that day', () {
      final r = InterestEngine.run(
        openingBalanceMinor: _million,
        from: '2027-01-01',
        to: '2027-01-31',
        changes: const [(date: '2027-01-16', deltaMinor: _million)],
        rates: _flat(600),
        terms: _terms(),
        capitalize: false,
      );
      // 100 000 000 * 600 * (31 + 16) / 3 600 000 = 783 333.3
      expect(r.closes.single.grossMinor, 783333);
      expect(r.endBalanceMinor, 2 * _million);
    });

    test('a negative balance accrues 0 but stays negative', () {
      final r = InterestEngine.run(
        openingBalanceMinor: -_million,
        from: '2027-01-01',
        to: '2027-01-31',
        changes: const [(date: '2027-01-16', deltaMinor: 2 * _million)],
        rates: _flat(600),
        terms: _terms(),
        capitalize: false,
      );
      // Only 16..31 Jan (16 days) at +100 000 000: 266 666.67.
      expect(r.closes.single.grossMinor, 266667);
      final overdrawn = InterestEngine.run(
        openingBalanceMinor: -_million,
        from: '2027-01-01',
        to: '2027-01-31',
        rates: _flat(600),
        terms: _terms(),
        capitalize: true,
      );
      expect(overdrawn.closes.single.grossMinor, 0);
      expect(overdrawn.endBalanceMinor, -_million);
    });

    test('with a maturity, any compounding closes on the last accrual day', () {
      final r = InterestEngine.run(
        openingBalanceMinor: 50000000,
        from: '2027-01-01',
        to: '2027-08-31',
        rates: _flat(835),
        terms: _terms(kind: SavingsKind.certificate, maturityOn: '2027-07-15'),
        capitalize: false,
      );
      expect(r.closes.map((c) => c.date), [
        '2027-01-31',
        '2027-02-28',
        '2027-03-31',
        '2027-04-30',
        '2027-05-31',
        '2027-06-30',
        '2027-07-14',
      ]);
      // 50 000 000 * 835 * 14 / 3 600 000 = 162 361.1
      expect(r.closes.last.grossMinor, 162361);
      expect(r.pendingGrossMinor, 0);
    });

    test('atMaturity closes the day before maturity; that day does not accrue', () {
      final r = InterestEngine.run(
        openingBalanceMinor: 50000000,
        from: '2027-01-01',
        to: '2027-07-15',
        rates: _flat(835),
        terms: _terms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2027-07-01',
        ),
        capitalize: false,
      );
      expect(r.closes, [
        (date: '2027-06-30', grossMinor: 2099097, withholdingMinor: 209910, netMinor: 1889187),
      ]);
      expect(r.pendingGrossMinor, 0);
    });
  });

  group('CertificateMath', () {
    final terms = _terms(
      compounding: Compounding.atMaturity,
      kind: SavingsKind.certificate,
      maturityOn: '2027-07-01',
    );

    test('maturity adds months clamped to the end of the month', () {
      expect(CertificateMath.maturity('2027-01-01', 6), '2027-07-01');
      expect(CertificateMath.maturity('2027-08-31', 6), '2028-02-29');
      expect(CertificateMath.maturity('2027-01-31', 1), '2027-02-28');
    });

    test('addMonthsClamped also goes back in time', () {
      expect(addMonthsClamped('2027-03-31', -1), '2027-02-28');
      expect(addMonthsClamped('2027-01-15', -1), '2026-12-15');
      expect(addMonthsClamped('2027-01-31', -13), '2025-12-31');
      expect(addMonthsClamped('2027-05-10', -12), '2026-05-10');
      expect(addMonthsClamped('2027-05-10', 0), '2027-05-10');
    });

    test('daysBetween counts calendar days, across DST and leap years', () {
      expect(daysBetween('2027-01-01', '2027-01-01'), 0);
      expect(daysBetween('2027-01-01', '2027-12-31'), 364);
      expect(daysBetween('2028-02-28', '2028-03-01'), 2);
      expect(daysBetween('2027-03-10', '2027-03-15'), 5);
      expect(daysBetween('2027-01-10', '2027-01-01'), -9);
    });

    test('interest at maturity', () {
      final close = CertificateMath.atMaturity(
        principalMinor: 50000000,
        startOn: '2027-01-01',
        maturityOn: '2027-07-01',
        rates: _flat(835),
        terms: terms,
      );
      expect(close, (
        date: '2027-06-30',
        grossMinor: 2099097,
        withholdingMinor: 209910,
        netMinor: 1889187,
      ));
    });

    test('cancel today: penalty on gross, withholding on gross minus penalty', () {
      final c = CertificateMath.cancelToday(
        principalMinor: 50000000,
        startOn: '2027-01-01',
        maturityOn: '2027-07-01',
        rates: _flat(835),
        terms: terms,
        today: '2027-04-01',
        earlyPenaltyBp: 1000,
      );
      expect(c, (
        grossMinor: 1043750,
        penaltyMinor: 104375,
        withholdingMinor: 93938,
        netMinor: 845437,
      ));
    });

    test('cancel on the start day earns nothing', () {
      final c = CertificateMath.cancelToday(
        principalMinor: 50000000,
        startOn: '2027-01-01',
        maturityOn: '2027-07-01',
        rates: _flat(835),
        terms: terms,
        today: '2027-01-01',
        earlyPenaltyBp: 1000,
      );
      expect(c, (grossMinor: 0, penaltyMinor: 0, withholdingMinor: 0, netMinor: 0));
    });

    test('nextTerm is the first renewal after today', () {
      expect(
        CertificateMath.nextTerm(maturityOn: '2027-07-01', termMonths: 6, today: '2027-08-01'),
        '2028-01-01',
      );
      expect(
        CertificateMath.nextTerm(maturityOn: '2027-07-01', termMonths: 6, today: '2028-01-01'),
        '2028-07-01',
      );
      // Renewals are counted from the original maturity, so the day does not
      // drift after a short month.
      expect(
        CertificateMath.nextTerm(maturityOn: '2027-08-31', termMonths: 6, today: '2028-03-01'),
        '2028-08-31',
      );
    });
  });

  group('InterestEngine.project', () {
    test('3 months from 2026-12-31 equals run January..March capitalizing', () {
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2026-12-31',
        horizonsMonths: const [3],
        rateBp: 600,
        terms: _terms(),
      );
      expect(rows, [
        (months: 3, balanceMinor: 101356077, interestNetMinor: 1356077, outOfRange: false),
      ]);
    });

    test('monthly contribution lands on day 1', () {
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2026-12-31',
        horizonsMonths: const [1],
        monthlyContributionMinor: 1000000,
        rateBp: 600,
        terms: _terms(),
      );
      // 101 000 000 * 600 * 31 / 3 600 000 = 521 833.3; net 521 833 - 52 183
      expect(rows.single, (
        months: 1,
        balanceMinor: 101469650,
        interestNetMinor: 469650,
        outOfRange: false,
      ));
    });

    test('simple interest includes the pending net but not in the balance', () {
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2026-12-31',
        horizonsMonths: const [1],
        rateBp: 600,
        terms: _terms(compounding: Compounding.none),
      );
      expect(rows.single, (
        months: 1,
        balanceMinor: _million,
        interestNetMinor: 465000,
        outOfRange: false,
      ));
    });

    test('horizon end is clamped to the end of the month', () {
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2027-01-31',
        horizonsMonths: const [1],
        rateBp: 600,
        terms: _terms(),
      );
      // 1..28 Feb, closed on 28 Feb: 100 000 000 * 600 * 28 / 3 600 000.
      expect(rows.single, (
        months: 1,
        balanceMinor: _million + 420000,
        interestNetMinor: 420000,
        outOfRange: false,
      ));
    });

    test('several horizons in one pass match single-horizon calls', () {
      final sw = Stopwatch()..start();
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2026-12-31',
        horizonsMonths: const [3, 6, 12, 24, 600],
        monthlyContributionMinor: 500000,
        rateBp: 650,
        terms: _terms(),
      );
      sw.stop();
      expect(rows.map((r) => r.months), [3, 6, 12, 24, 600]);
      for (final months in const [3, 6, 12, 24, 600]) {
        final single = InterestEngine.project(
          balanceMinor: _million,
          today: '2026-12-31',
          horizonsMonths: [months],
          monthlyContributionMinor: 500000,
          rateBp: 650,
          terms: _terms(),
        );
        expect(rows.firstWhere((r) => r.months == months), single.single);
      }
      expect(rows.last.balanceMinor, greaterThan(rows[3].balanceMinor));
      // Generous bound: only catches a per-day blow-up, not machine speed.
      expect(sw.elapsedMilliseconds, lessThan(20000));
    });

    test('keeps the caller order for unsorted horizons', () {
      final rows = InterestEngine.project(
        balanceMinor: _million,
        today: '2026-12-31',
        horizonsMonths: const [12, 3],
        rateBp: 600,
        terms: _terms(),
      );
      expect(rows.map((r) => r.months), [12, 3]);
      expect(rows[1].balanceMinor, 101356077);
    });

    test('certificate paid to another account keeps the same principal after renewal', () {
      List<ProjectionRow> project({required bool reinvest, int? renew}) => InterestEngine.project(
        balanceMinor: 1000000,
        today: '2026-12-10',
        horizonsMonths: const [24],
        rateBp: 600,
        terms: InterestTerms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2027-12-10',
          renewTermMonths: renew,
          reinvest: reinvest,
        ),
      );
      for (final renew in [null, 12]) {
        final paid = project(reinvest: false, renew: renew).single;
        final reinvested = project(reinvest: true, renew: renew).single;
        // Paid out: the balance is the principal, whatever interest accrued.
        expect(paid.balanceMinor, 1000000, reason: 'renew=$renew');
        expect(paid.interestNetMinor, greaterThan(0));
        expect(reinvested.balanceMinor, greaterThan(1000000), reason: 'renew=$renew');
      }
      // Hand values on the same 1 000 000 principal at 6 %, base 360, 10 % ISR:
      // term 1 (364 days) net 54600; term 2 (366 days) net 54900; the day
      // pending at the horizon adds 150.
      final first = project(reinvest: false).single.interestNetMinor;
      final twoTerms = project(reinvest: false, renew: 12).single.interestNetMinor;
      expect(first, 54600);
      expect(twoTerms, 109650);
      expect(project(reinvest: true, renew: 12).single.interestNetMinor, greaterThan(twoTerms));
    });

    test('InterestTerms.of reads the payout of a certificate', () {
      SavingsProfile cert(CertificatePayout payout) => SavingsProfile(
        id: 'p',
        accountId: 'a',
        institution: SavingsInstitution.bank,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        startOn: '2026-01-01',
        termMonths: 12,
        maturityOn: '2027-01-01',
        autoRenew: true,
        payout: payout,
        payoutAccountId: payout == CertificatePayout.account ? 'b' : null,
        earlyPenaltyBp: 0,
      );
      expect(InterestTerms.of(cert(CertificatePayout.account)).reinvest, isFalse);
      expect(InterestTerms.of(cert(CertificatePayout.reinvest)).reinvest, isTrue);
    });
  });

  group('InterestEngine.project range', () {
    test('absurd inputs mark the rows past kMaxAbsMinor out of range', () {
      final rows = InterestEngine.project(
        balanceMinor: kMaxAbsMinor,
        today: '2026-12-31',
        horizonsMonths: const [600, 1, 24],
        monthlyContributionMinor: kMaxAbsMinor,
        rateBp: 100000,
        terms: _terms(),
      );
      expect(rows.map((r) => (r.months, r.outOfRange)), [(600, true), (1, true), (24, true)]);
    });

    test('in-range rows before the limit keep their amounts', () {
      final rows = InterestEngine.project(
        balanceMinor: 500000000000000,
        today: '2026-12-31',
        horizonsMonths: const [1, 600],
        rateBp: 100000,
        terms: _terms(),
      );
      expect(rows.first.outOfRange, isFalse);
      expect(rows.first.balanceMinor, greaterThan(500000000000000));
      expect(rows.first.balanceMinor, lessThanOrEqualTo(kMaxAbsMinor));
      expect(rows.last.outOfRange, isTrue);
    });

    test('firstMonthReaching: a target the balance passes is still reached', () {
      expect(
        InterestEngine.firstMonthReaching(
          balanceMinor: 900000000000000,
          targetMinor: kMaxAbsMinor,
          today: '2026-12-31',
          maxMonths: 600,
          rateBp: 100000,
          terms: _terms(),
        ),
        isNotNull,
      );
    });
  });

  group('InterestEngine.firstMonthReaching', () {
    int? viaProject(
      int balance,
      int target,
      int monthly,
      int rate,
      InterestTerms terms,
      String today,
    ) {
      final rows = InterestEngine.project(
        balanceMinor: balance,
        today: today,
        horizonsMonths: [for (var m = 1; m <= 120; m++) m],
        monthlyContributionMinor: monthly,
        rateBp: rate,
        terms: terms,
      );
      for (final row in rows) {
        if (row.balanceMinor >= target) return row.months;
      }
      return null;
    }

    test('matches the first projected month reaching the target', () {
      final termsList = [
        _terms(),
        _terms(compounding: Compounding.quarterly),
        _terms(compounding: Compounding.none),
        _terms(compounding: Compounding.none, kind: SavingsKind.christmas),
        _terms(
          compounding: Compounding.atMaturity,
          kind: SavingsKind.certificate,
          maturityOn: '2027-06-30',
        ),
      ];
      final cases = [
        (0, 1000000, 50000, 1200),
        (_million, _million + 500000, 0, 600),
        (100000, 110000, 0, 1200),
        (0, 1000, 0, 1200),
        (0, 7, 7, 0),
        (5000, 4000000, 30000, 450),
      ];
      for (final today in ['2026-12-31', '2027-01-10', '2027-01-31']) {
        for (final terms in termsList) {
          for (final (balance, target, monthly, rate) in cases) {
            expect(
              InterestEngine.firstMonthReaching(
                balanceMinor: balance,
                targetMinor: target,
                today: today,
                maxMonths: 120,
                monthlyContributionMinor: monthly,
                rateBp: rate,
                terms: terms,
              ),
              viaProject(balance, target, monthly, rate, terms, today),
              reason: '$today $balance $target $monthly $rate ${terms.compounding}',
            );
          }
        }
      }
    });

    test('null when not reached within maxMonths', () {
      expect(
        InterestEngine.firstMonthReaching(
          balanceMinor: 0,
          targetMinor: 13,
          today: '2027-01-10',
          maxMonths: 12,
          monthlyContributionMinor: 1,
          rateBp: 0,
          terms: _terms(),
        ),
        isNull,
      );
    });
  });
}
