import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_schedule_changes.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:flutter_test/flutter_test.dart';

Loan _loan(InterestMethod m, {int principal = 1200000, int bp = 1200}) => Loan(
  id: 'l1',
  name: 'Prestamo',
  direction: LoanDirection.payable,
  accountId: 'a1',
  principalMinor: principal,
  currencyCode: 'DOP',
  interestRateBp: bp,
  interestMethod: m,
  startOn: '2026-01-01',
  termCount: m == InterestMethod.interestOnly ? null : 12,
  frequency: LoanFrequency.monthly,
  status: LoanStatus.active,
  remainingPrincipalMinor: principal,
);

List<LoanInstallment> _installments(Loan loan) {
  final plan = Amortization.plan(
    principalMinor: loan.principalMinor,
    rateBp: loan.interestRateBp,
    method: loan.interestMethod,
    frequency: loan.frequency,
    termCount: 12,
    firstDueOn: '2026-01-01',
  );
  return [
    for (final p in plan)
      LoanInstallment(
        id: 'i${p.seq}',
        loanId: loan.id,
        seq: p.seq,
        dueOn: p.dueOn,
        principalMinor: p.principalMinor,
        interestMinor: p.interestMinor,
        paidMinor: p.seq <= 3 ? p.principalMinor + p.interestMinor : (p.seq == 4 ? 1000 : 0),
        status: p.seq <= 3
            ? InstallmentStatus.paid
            : (p.seq == 4 ? InstallmentStatus.partial : InstallmentStatus.due),
      ),
  ];
}

LoanInsurance _ins(String id, int amount, String from, [String? to]) => LoanInsurance(
  id: id,
  loanId: 'l1',
  kind: InsuranceKind.life,
  amountMinor: amount,
  effectiveOn: from,
  endsOn: to,
);

void main() {
  group('afterRateChange', () {
    test('french only rebuilds open rows 5-12 and keeps principal exact', () {
      final loan = _loan(InterestMethod.french);
      final inst = _installments(loan);
      final open = inst.where((i) => i.seq >= 5).toList();
      final remaining = open.fold<int>(0, (a, b) => a + b.principalMinor);
      final rows = LoanScheduleChanges.afterRateChange(
        installments: inst,
        effectiveOn: '2026-04-15',
        newRateBp: 2400,
        loan: loan,
        remainingPrincipalMinor: remaining,
      );
      expect(rows.length, 8);
      expect(rows.map((r) => r.seq), [for (var s = 5; s <= 12; s++) s]);
      expect(rows.map((r) => r.dueOn), open.map((i) => i.dueOn));
      expect(rows.fold<int>(0, (a, b) => a + b.principalMinor), remaining);
      final oldPay = open.first.principalMinor + open.first.interestMinor;
      expect(rows.first.principalMinor + rows.first.interestMinor, greaterThan(oldPay));
    });

    test('flat uses the original principal times the new rate', () {
      final loan = _loan(InterestMethod.flat);
      final inst = _installments(loan);
      final rows = LoanScheduleChanges.afterRateChange(
        installments: inst,
        effectiveOn: '2026-04-15',
        newRateBp: 2400,
        loan: loan,
        remainingPrincipalMinor: 800000,
      );
      expect(rows.length, 8);
      // 1200000 * 2400 / 120000 = 24000
      expect(rows.every((r) => r.interestMinor == 24000), isTrue);
      expect(rows.map((r) => r.principalMinor), inst.skip(4).map((i) => i.principalMinor));
    });

    test('interestOnly charges remaining times the new rate', () {
      final loan = _loan(InterestMethod.interestOnly, bp: 24000);
      final inst = [
        for (var s = 1; s <= 3; s++)
          LoanInstallment(
            id: 'i$s',
            loanId: 'l1',
            seq: s,
            dueOn: '2026-0${s + 1}-01',
            principalMinor: 0,
            interestMinor: 200000,
            status: InstallmentStatus.due,
          ),
      ];
      final rows = LoanScheduleChanges.afterRateChange(
        installments: inst,
        effectiveOn: '2026-02-15',
        newRateBp: 12000,
        loan: loan,
        remainingPrincipalMinor: 1000000,
      );
      expect(rows.map((r) => r.seq), [2, 3]);
      expect(rows.every((r) => r.interestMinor == 100000 && r.principalMinor == 0), isTrue);
    });

    test('none throws', () {
      final loan = _loan(InterestMethod.none, bp: 0);
      expect(
        () => LoanScheduleChanges.afterRateChange(
          installments: _installments(loan),
          effectiveOn: '2026-04-15',
          newRateBp: 1200,
          loan: loan,
          remainingPrincipalMinor: 1000,
        ),
        throwsArgumentError,
      );
    });
  });

  group('insuranceFor', () {
    final list = [
      _ins('a', 150000, '2026-01-01', '2026-07-01'),
      _ins('b', 165000, '2026-07-01'),
      _ins('c', 50000, '2026-01-01'),
    ];
    test('sums the policies in force', () {
      expect(LoanScheduleChanges.insuranceFor('2026-06-30', list), 200000);
      expect(LoanScheduleChanges.insuranceFor('2026-07-01', list), 215000);
      expect(LoanScheduleChanges.insuranceFor('2025-12-31', list), 0);
    });
  });
}
