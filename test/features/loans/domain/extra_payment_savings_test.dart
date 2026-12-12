import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/extra_payment_savings.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:flutter_test/flutter_test.dart';

Loan _loan({InterestMethod method = InterestMethod.french, int rateBp = 1200}) => Loan(
  id: 'l1',
  name: 'Moto',
  direction: LoanDirection.payable,
  accountId: 'a1',
  principalMinor: 120000,
  currencyCode: 'DOP',
  interestRateBp: rateBp,
  interestMethod: method,
  startOn: '2026-12-01',
  termCount: 12,
  frequency: LoanFrequency.monthly,
  status: LoanStatus.active,
  remainingPrincipalMinor: 120000,
);

List<LoanInstallment> _rows(Loan loan) {
  final plan = Amortization.plan(
    principalMinor: loan.principalMinor,
    rateBp: loan.interestRateBp,
    method: loan.interestMethod,
    termCount: loan.termCount!,
    frequency: loan.frequency,
    firstDueOn: '2027-01-01',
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
        status: InstallmentStatus.due,
      ),
  ];
}

void main() {
  test('french: each mode saves what the replanned schedule drops', () {
    final loan = _loan();
    final rows = _rows(loan);
    final open = [
      for (final r in rows)
        PlannedInstallment(
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
        ),
    ];
    int expected(ExtraPaymentMode mode) => Amortization.interestSaving(
      open,
      Amortization.replan(
        open: open,
        remainingPrincipalMinor: 120000 - 30000,
        rateBp: 1200,
        method: InterestMethod.french,
        frequency: LoanFrequency.monthly,
        mode: mode,
      ),
    );

    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: rows,
      principalMinor: 30000,
      payments: const [],
    );
    expect(s.reduceTerm, expected(ExtraPaymentMode.reduceTerm));
    expect(s.lowerInstallment, expected(ExtraPaymentMode.lowerInstallment));
    expect(s.reduceTerm, greaterThan(s.lowerInstallment));
    expect(s.lowerInstallment, greaterThan(0));
  });

  test('flat and none save nothing', () {
    for (final method in [InterestMethod.flat, InterestMethod.none]) {
      final loan = _loan(method: method, rateBp: method == InterestMethod.none ? 0 : 1200);
      final s = ExtraPaymentSavings.compute(
        loan: loan,
        installments: _rows(loan),
        principalMinor: 30000,
        payments: const [],
      );
      expect(s, (reduceTerm: 0, lowerInstallment: 0));
    }
  });

  test('an extra covering the whole balance saves all the open interest', () {
    final loan = _loan();
    final rows = _rows(loan);
    final all = rows.fold<int>(0, (a, r) => a + r.interestMinor);
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: rows,
      principalMinor: 999999,
      payments: const [],
    );
    expect(s, (reduceTerm: all, lowerInstallment: all));
  });

  test('a non-positive amount saves nothing', () {
    final loan = _loan();
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: _rows(loan),
      principalMinor: 0,
      payments: const [],
    );
    expect(s, (reduceTerm: 0, lowerInstallment: 0));
  });

  test('a partial row uses its recorded parts, not the waterfall (R25)', () {
    final base = _loan();
    final rows = _rows(base);
    // Row 1 got 5000 as principal only.
    rows[0] = rows[0].copyWith(paidMinor: 5000, status: InstallmentStatus.partial);
    final loan = base.copyWith(remainingPrincipalMinor: 120000 - 5000);
    final payments = [
      const LoanPayment(
        id: 'p1',
        loanId: 'l1',
        installmentId: 'i1',
        paidOn: '2026-12-10',
        kind: LoanPaymentKind.installment,
        principalMinor: 5000,
      ),
    ];
    final dues = [
      for (final r in rows.skip(1))
        PlannedInstallment(
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
        ),
    ];
    final unpaidPartial = rows[0].principalMinor - 5000;
    final expected = Amortization.interestSaving(
      dues,
      Amortization.replan(
        open: dues,
        remainingPrincipalMinor: 115000 - 30000 - unpaidPartial,
        rateBp: 1200,
        method: InterestMethod.french,
        frequency: LoanFrequency.monthly,
        mode: ExtraPaymentMode.lowerInstallment,
      ),
    );
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: rows,
      principalMinor: 30000,
      payments: payments,
    );
    expect(s.lowerInstallment, expected);
  });

  test('after a rate change the savings use the rate in force, not the loan own', () {
    // Created at 12 %, then 24 % from 2026-12-15: rows priced at 24 %.
    final loan = _loan();
    final rows = _rows(_loan(rateBp: 2400));
    final open = [
      for (final r in rows)
        PlannedInstallment(
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
        ),
    ];
    int expected(ExtraPaymentMode mode) => Amortization.interestSaving(
      open,
      Amortization.replan(
        open: open,
        remainingPrincipalMinor: 120000 - 30000,
        rateBp: 2400,
        method: InterestMethod.french,
        frequency: LoanFrequency.monthly,
        mode: mode,
      ),
    );
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: rows,
      principalMinor: 30000,
      payments: const [],
      rateChanges: const [
        LoanRateChange(id: 'r1', loanId: 'l1', effectiveOn: '2026-12-15', rateBp: 2400),
      ],
    );
    expect(s.reduceTerm, expected(ExtraPaymentMode.reduceTerm));
    expect(s.lowerInstallment, expected(ExtraPaymentMode.lowerInstallment));
  });

  test('a loan created at 0 % saves interest once a rate change applies', () {
    final loan = _loan(rateBp: 0);
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: _rows(_loan(rateBp: 2400)),
      principalMinor: 30000,
      payments: const [],
      rateChanges: const [
        LoanRateChange(id: 'r1', loanId: 'l1', effectiveOn: '2026-12-15', rateBp: 2400),
      ],
    );
    expect(s.lowerInstallment, greaterThan(0));
  });

  test('a rate change dated inside the open rows applies to the rows after it', () {
    // 12 % until 2027-06-15, then 24 %: rows from 2027-07-01 at 24 %.
    const changeOn = '2027-06-15';
    List<PlannedInstallment> laterAt24(List<PlannedInstallment> rows) {
      final early = [
        for (final r in rows)
          if (r.dueOn.compareTo(changeOn) <= 0) r,
      ];
      final late = [
        for (final r in rows)
          if (r.dueOn.compareTo(changeOn) > 0) r,
      ];
      return [
        ...early,
        ...Amortization.rebuild(
          open: late,
          principalMinor: late.fold<int>(0, (a, r) => a + r.principalMinor),
          interestMinor: 0,
          rateBp: 2400,
          method: InterestMethod.french,
          frequency: LoanFrequency.monthly,
        ),
      ];
    }

    final loan = _loan();
    final before = laterAt24([
      for (final r in _rows(loan))
        PlannedInstallment(
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
        ),
    ]);
    final rows = [
      for (final p in before)
        LoanInstallment(
          id: 'i${p.seq}',
          loanId: loan.id,
          seq: p.seq,
          dueOn: p.dueOn,
          principalMinor: p.principalMinor,
          interestMinor: p.interestMinor,
          status: InstallmentStatus.due,
        ),
    ];
    int expected(ExtraPaymentMode mode) => Amortization.interestSaving(
      before,
      laterAt24(
        Amortization.replan(
          open: before,
          remainingPrincipalMinor: 120000 - 30000,
          rateBp: 1200,
          method: InterestMethod.french,
          frequency: LoanFrequency.monthly,
          mode: mode,
        ),
      ),
    );
    final s = ExtraPaymentSavings.compute(
      loan: loan,
      installments: rows,
      principalMinor: 30000,
      payments: const [],
      rateChanges: const [
        LoanRateChange(id: 'r1', loanId: 'l1', effectiveOn: changeOn, rateBp: 2400),
      ],
    );
    expect(s.reduceTerm, expected(ExtraPaymentMode.reduceTerm));
    expect(s.lowerInstallment, expected(ExtraPaymentMode.lowerInstallment));
  });
}
