import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

int _sumP(List<PlannedInstallment> l) => l.fold(0, (a, b) => a + b.principalMinor);
int _sumI(List<PlannedInstallment> l) => l.fold(0, (a, b) => a + b.interestMinor);

List<PlannedInstallment> _plan(
  int p,
  int bp,
  InterestMethod m, {
  int n = 12,
  LoanFrequency f = LoanFrequency.monthly,
  int? days,
}) => Amortization.plan(
  principalMinor: p,
  rateBp: bp,
  method: m,
  frequency: f,
  intervalDays: days,
  termCount: n,
  firstDueOn: '2027-01-31',
);

void main() {
  group('plan', () {
    test('none splits principal, first parts take remainder', () {
      final plan = _plan(100000, 0, InterestMethod.none, n: 3);
      expect(plan.map((e) => e.principalMinor), [33334, 33333, 33333]);
      expect(_sumI(plan), 0);
      expect(plan.map((e) => e.seq), [1, 2, 3]);
    });

    test('flat total interest spread evenly', () {
      final plan = _plan(120000, 1200, InterestMethod.flat);
      expect(plan.every((e) => e.interestMinor == 1200), isTrue);
      expect(_sumI(plan), 14400);
      expect(_sumP(plan) + _sumI(plan), 134400);
    });

    test('french DOP reference', () {
      final plan = _plan(10000000, 1800, InterestMethod.french);
      for (var i = 0; i < 11; i++) {
        expect(plan[i].principalMinor + plan[i].interestMinor, 916800);
      }
      expect(plan.first.interestMinor, 150000);
      expect(_sumP(plan), 10000000);
      expect(Amortization.remainingAfter(plan, 0), 10000000);
      expect(Amortization.remainingAfter(plan, 12), 0);
    });

    test('interestOnly has no schedule yet', () {
      expect(() => _plan(1000, 1200, InterestMethod.interestOnly, n: 3), throwsArgumentError);
    });

    for (final m in InterestMethod.values.where((m) => m != InterestMethod.interestOnly)) {
      test('exact principal sum for JPY and KWD ($m)', () {
        for (final p in [1234567, 9999999, 1000]) {
          final plan = _plan(p, 1350, m, n: 7);
          expect(_sumP(plan), p);
          expect(plan.length, 7);
        }
      });
    }

    test('french rate 0 equals none', () {
      expect(
        _plan(100000, 0, InterestMethod.french, n: 3),
        _plan(100000, 0, InterestMethod.none, n: 3),
      );
    });

    test('termCount 1 is principal plus one period of interest', () {
      final plan = _plan(10000000, 1800, InterestMethod.french, n: 1);
      expect(plan, hasLength(1));
      expect(plan.first.principalMinor, 10000000);
      expect(plan.first.interestMinor, 150000);
    });

    test('custom frequency uses days over 365', () {
      final plan = _plan(
        10000000,
        3650,
        InterestMethod.french,
        n: 2,
        f: LoanFrequency.custom,
        days: 10,
      );
      // 3650 bp * 10 / (10000 * 365) = 1% per period.
      expect(plan.first.interestMinor, 100000);
      expect(_sumP(plan), 10000000);
    });
  });

  group('dates', () {
    test('monthly clamps and returns to original day', () {
      final d = Amortization.dueDates(
        frequency: LoanFrequency.monthly,
        firstDueOn: '2027-01-31',
        count: 4,
      );
      expect(d, ['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
      final leap = Amortization.dueDates(
        frequency: LoanFrequency.monthly,
        firstDueOn: '2028-01-31',
        count: 2,
      );
      expect(leap.last, '2028-02-29');
    });

    test('biweekly, weekly, custom', () {
      List<String> d(LoanFrequency f, [int? n]) =>
          Amortization.dueDates(frequency: f, intervalDays: n, firstDueOn: '2027-01-01', count: 2);
      expect(d(LoanFrequency.biweekly).last, '2027-01-15');
      expect(d(LoanFrequency.weekly).last, '2027-01-08');
      expect(d(LoanFrequency.custom, 10).last, '2027-01-11');
    });

    test('default first due date', () {
      expect(
        Amortization.firstDueOnDefault(LoanFrequency.monthly, null, '2027-01-31'),
        '2027-02-28',
      );
      expect(
        Amortization.firstDueOnDefault(LoanFrequency.weekly, null, '2027-01-01'),
        '2027-01-08',
      );
      expect(Amortization.firstDueOnDefault(LoanFrequency.custom, 10, '2027-01-01'), '2027-01-11');
    });
  });

  group('replan', () {
    final french = _plan(10000000, 1800, InterestMethod.french);
    final open = french.sublist(3);
    final remaining = Amortization.remainingAfter(french, 3);

    List<PlannedInstallment> run(
      List<PlannedInstallment> o,
      int rem,
      InterestMethod m,
      ExtraPaymentMode mode,
    ) => Amortization.replan(
      open: o,
      remainingPrincipalMinor: rem,
      rateBp: 1800,
      method: m,
      frequency: LoanFrequency.monthly,
      mode: mode,
    );

    test('french reduceTerm keeps the payment, fewer installments, saves interest', () {
      final after = run(
        open,
        remaining - 2000000,
        InterestMethod.french,
        ExtraPaymentMode.reduceTerm,
      );
      expect(after.length, lessThan(open.length));
      expect(after.first.principalMinor + after.first.interestMinor, 916800);
      expect(_sumP(after), remaining - 2000000);
      expect(Amortization.interestSaving(open, after), greaterThan(0));
      expect(after.first.seq, open.first.seq);
      expect(after.map((e) => e.dueOn), open.take(after.length).map((e) => e.dueOn));
    });

    test('french lowerInstallment keeps count, lowers payment', () {
      final after = run(
        open,
        remaining - 2000000,
        InterestMethod.french,
        ExtraPaymentMode.lowerInstallment,
      );
      expect(after.length, open.length);
      expect(after.first.principalMinor + after.first.interestMinor, lessThan(916800));
      expect(_sumP(after), remaining - 2000000);
      expect(Amortization.interestSaving(open, after), greaterThan(0));
    });

    test('flat saves 0 in both modes', () {
      final flat = _plan(120000, 1200, InterestMethod.flat);
      final o = flat.sublist(2);
      final rem = Amortization.remainingAfter(flat, 2) - 25000;
      final reduce = run(o, rem, InterestMethod.flat, ExtraPaymentMode.reduceTerm);
      final lower = run(o, rem, InterestMethod.flat, ExtraPaymentMode.lowerInstallment);
      expect(reduce.length, lessThan(o.length));
      expect(lower.length, o.length);
      expect(_sumP(reduce), rem);
      expect(_sumP(lower), rem);
      expect(Amortization.interestSaving(o, reduce), 0);
      expect(Amortization.interestSaving(o, lower), 0);
      expect(reduce.first.seq, o.first.seq);
    });
  });

  group('fix regressions', () {
    for (final c in [(20000, 50, 360), (11, 1350, 7), (5, 1350, 7)]) {
      test('french plan keeps termCount for ${c.$1}/${c.$2}/${c.$3}', () {
        final plan = _plan(c.$1, c.$2, InterestMethod.french, n: c.$3);
        expect(plan.length, c.$3);
        expect(_sumP(plan), c.$1);
        expect(plan.map((e) => e.seq), [for (var i = 1; i <= c.$3; i++) i]);
      });
    }

    test('lowerInstallment keeps open count for a small balance', () {
      final plan = _plan(100, 1350, InterestMethod.french, n: 7);
      final open = plan.sublist(2);
      final after = Amortization.replan(
        open: open,
        remainingPrincipalMinor: 5,
        rateBp: 1350,
        method: InterestMethod.french,
        frequency: LoanFrequency.monthly,
        mode: ExtraPaymentMode.lowerInstallment,
      );
      expect(after.length, open.length);
      expect(_sumP(after), 5);
    });

    test('flat reduceTerm spreads dropped interest over kept installments', () {
      final flat = _plan(120000, 1200, InterestMethod.flat);
      final o = flat.sublist(2);
      final rem = Amortization.remainingAfter(flat, 2) - 25000;
      final after = Amortization.replan(
        open: o,
        remainingPrincipalMinor: rem,
        rateBp: 1200,
        method: InterestMethod.flat,
        frequency: LoanFrequency.monthly,
        mode: ExtraPaymentMode.reduceTerm,
      );
      final dropped = o.length - after.length;
      expect(dropped, greaterThan(0));
      expect(_sumI(after), _sumI(o));
      final cap = 1200 + ((_sumI(o) - 1200 * after.length) + after.length - 1) ~/ after.length;
      expect(after.every((e) => e.interestMinor <= cap), isTrue);
      expect(after.last.interestMinor, lessThanOrEqualTo(cap));
      expect(Amortization.interestSaving(o, after), 0);
    });
  });

  group('rebuild', () {
    List<PlannedInstallment> rebuild(
      List<PlannedInstallment> open,
      int principal,
      int interest,
      InterestMethod m, {
      int bp = 1200,
    }) => Amortization.rebuild(
      open: open,
      principalMinor: principal,
      interestMinor: interest,
      rateBp: bp,
      method: m,
      frequency: LoanFrequency.monthly,
    );

    test('french over the original rows gives back the original plan', () {
      final plan = _plan(120000, 1200, InterestMethod.french);
      final reduced = Amortization.replan(
        open: plan,
        remainingPrincipalMinor: 60000,
        rateBp: 1200,
        method: InterestMethod.french,
        frequency: LoanFrequency.monthly,
        mode: ExtraPaymentMode.reduceTerm,
      );
      expect(reduced.length, lessThan(12));
      final back = rebuild(plan, 120000, 0, InterestMethod.french);
      expect(back, plan);
      expect(_sumP(back), 120000);
    });

    test('french after a paid installment: totals exact over the open rows', () {
      final plan = _plan(120000, 1200, InterestMethod.french);
      final open = plan.sublist(1);
      final remaining = Amortization.remainingAfter(plan, 1);
      final back = rebuild(open, remaining, 0, InterestMethod.french);
      expect(back.map((e) => e.seq), [for (var i = 2; i <= 12; i++) i]);
      expect(back.map((e) => e.dueOn), open.map((e) => e.dueOn));
      expect(_sumP(back), remaining);
      for (var i = 0; i < back.length; i++) {
        expect((back[i].principalMinor - open[i].principalMinor).abs(), lessThanOrEqualTo(1));
        expect((back[i].interestMinor - open[i].interestMinor).abs(), lessThanOrEqualTo(1));
      }
    });

    test('flat spreads principal and the given interest exactly', () {
      final plan = _plan(100000, 1200, InterestMethod.flat, n: 3);
      final back = rebuild(plan, 100000, 3001, InterestMethod.flat);
      expect(back.map((e) => e.principalMinor), [33334, 33333, 33333]);
      expect(back.map((e) => e.interestMinor), [1001, 1000, 1000]);
      expect(back.map((e) => e.seq), [1, 2, 3]);
    });

    test('none keeps interest at zero', () {
      final plan = _plan(100000, 0, InterestMethod.none, n: 3);
      final back = rebuild(plan, 50000, 0, InterestMethod.none, bp: 0);
      expect(back.map((e) => e.principalMinor), [16667, 16667, 16666]);
      expect(_sumI(back), 0);
    });

    test('nothing to rebuild', () {
      final plan = _plan(100000, 0, InterestMethod.none, n: 3);
      expect(rebuild(const [], 100, 0, InterestMethod.none), isEmpty);
      expect(rebuild(plan, 0, 0, InterestMethod.none), isEmpty);
    });
  });

  group('raiseToFloors', () {
    test('raises rows below their floor and takes it from the last rows with slack', () {
      final r = Amortization.raiseToFloors([9125, 9125, 9125, 9125], [9900, 0, 0, 0]);
      expect(r, [9900, 9125, 9125, 8350]);
      expect(r.fold<int>(0, (a, b) => a + b), 4 * 9125);
    });

    test('spreads the deficit over several rows when one is not enough', () {
      final r = Amortization.raiseToFloors([10, 10, 3], [20, 0, 0]);
      expect(r, [20, 3, 0]);
    });

    test('throws when the floors add up to more than the values', () {
      expect(() => Amortization.raiseToFloors([5, 5], [6, 5]), throwsArgumentError);
    });

    test('leaves rows already at or above their floors', () {
      expect(Amortization.raiseToFloors([5, 6], [5, 0]), [5, 6]);
    });
  });

  group('interestOnlyRows', () {
    List<PlannedInstallment> rows({
      int remaining = 1000000,
      String through = '2026-04-30',
      int min = 1,
      String first = '2026-02-01',
    }) => Amortization.interestOnlyRows(
      remainingPrincipalMinor: remaining,
      rateBp: 24000,
      frequency: LoanFrequency.monthly,
      firstDueOn: first,
      startSeq: 1,
      throughOn: through,
      minCount: min,
    );

    test('one row per period through the date, principal 0', () {
      final r = rows();
      expect(r.map((e) => e.dueOn), ['2026-02-01', '2026-03-01', '2026-04-01']);
      expect(r.map((e) => e.seq), [1, 2, 3]);
      expect(r.every((e) => e.interestMinor == 200000 && e.principalMinor == 0), isTrue);
    });

    test('interest follows the remaining principal', () {
      expect(rows(remaining: 600000).first.interestMinor, 120000);
    });

    test('throughOn before first date still gives minCount rows', () {
      final r = rows(through: '2026-01-01');
      expect(r.length, 1);
      expect(r.single.dueOn, '2026-02-01');
    });
  });
}
