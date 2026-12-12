import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_charges.dart';
import 'package:flutter_test/flutter_test.dart';

Loan _loan({
  LateFeeKind kind = LateFeeKind.percent,
  int lateFeeBp = 500,
  int lateFeeMinor = 0,
  int grace = 5,
  int penaltyBp = 0,
  int? penaltyMonths,
  int closing = 0,
  InterestMethod method = InterestMethod.french,
  int? term = 2,
}) => Loan(
  id: 'l1',
  name: 'Prestamo',
  direction: LoanDirection.payable,
  accountId: 'a1',
  principalMinor: 1000000,
  currencyCode: 'DOP',
  interestRateBp: 1200,
  interestMethod: method,
  startOn: '2026-01-01',
  termCount: term,
  frequency: LoanFrequency.monthly,
  status: LoanStatus.active,
  remainingPrincipalMinor: 1000000,
  closingCostMinor: closing,
  lateFeeKind: kind,
  lateFeeBp: lateFeeBp,
  lateFeeMinor: lateFeeMinor,
  lateGraceDays: grace,
  prepayPenaltyBp: penaltyBp,
  prepayPenaltyMonths: penaltyMonths,
);

LoanInstallment _inst(int seq, int principal, int interest, int insurance) => LoanInstallment(
  id: 'i$seq',
  loanId: 'l1',
  seq: seq,
  dueOn: '2026-01-10',
  principalMinor: principal,
  interestMinor: interest,
  insuranceMinor: insurance,
  status: InstallmentStatus.due,
);

void main() {
  final inst = _inst(1, 100000, 0, 0);

  ({int amountMinor, int daysLate}) fee(Loan l, String on, {int charged = 0}) =>
      LoanCharges.lateFee(
        loan: l,
        installment: inst,
        pendingMinor: 100000,
        paidOn: on,
        alreadyChargedMinor: charged,
      );

  group('lateFee', () {
    test('within grace is zero', () {
      expect(fee(_loan(), '2026-01-14').amountMinor, 0);
    });
    test('percent, one period', () {
      final r = fee(_loan(), '2026-01-20');
      expect(r.amountMinor, 5000);
      expect(r.daysLate, 10);
    });
    test('percent, two periods', () {
      expect(fee(_loan(), '2026-02-20').amountMinor, 10000);
    });
    test('subtracts already charged, floor 0', () {
      expect(fee(_loan(), '2026-02-20', charged: 5000).amountMinor, 5000);
      expect(fee(_loan(), '2026-02-20', charged: 20000).amountMinor, 0);
    });
    test('fixed per period', () {
      final l = _loan(kind: LateFeeKind.fixed, lateFeeMinor: 50000);
      expect(fee(l, '2026-02-20').amountMinor, 100000);
    });
    test('none is zero', () {
      expect(fee(_loan(kind: LateFeeKind.none), '2026-02-20').amountMinor, 0);
    });
    test('rounds half-even once over the full product', () {
      // 100001 * 5 bp * 1 = 50.0005 -> 50 ; 30003*5/10000 = 15.0015 -> 15
      final r = LoanCharges.lateFee(
        loan: _loan(lateFeeBp: 5),
        installment: inst,
        pendingMinor: 30003,
        paidOn: '2026-01-20',
      );
      expect(r.amountMinor, 15);
    });
  });

  group('prepayPenalty', () {
    test('inside window', () {
      final l = _loan(penaltyBp: 300, penaltyMonths: 36);
      expect(
        LoanCharges.prepayPenalty(loan: l, principalMinor: 1000000, paidOn: '2027-06-01'),
        30000,
      );
    });
    test('after window', () {
      final l = _loan(penaltyBp: 300, penaltyMonths: 36);
      expect(LoanCharges.prepayPenalty(loan: l, principalMinor: 1000000, paidOn: '2029-01-01'), 0);
    });
    test('no window means always', () {
      final l = _loan(penaltyBp: 300);
      expect(
        LoanCharges.prepayPenalty(loan: l, principalMinor: 1000000, paidOn: '2035-01-01'),
        30000,
      );
    });
  });

  group('realCost', () {
    test('received and total', () {
      final r = LoanCharges.realCost(
        loan: _loan(closing: 35000),
        installments: [_inst(1, 500000, 10000, 2000), _inst(2, 500000, 5000, 2000)],
        payments: const [],
      );
      expect(r, isNotNull);
      expect(r!.receivedMinor, 965000);
      expect(r.totalToPayMinor, 1054000);
    });
    test('null for interestOnly or no term', () {
      expect(
        LoanCharges.realCost(
          loan: _loan(method: InterestMethod.interestOnly, term: null),
          installments: const [],
          payments: const [],
        ),
        isNull,
      );
      expect(
        LoanCharges.realCost(loan: _loan(term: null), installments: const [], payments: const []),
        isNull,
      );
    });
  });
  group('realCost after extra payments', () {
    LoanPayment payment(String id, LoanPaymentKind kind, int principal, {int fee = 0}) =>
        LoanPayment(
          id: id,
          loanId: 'l1',
          paidOn: '2026-02-15',
          kind: kind,
          principalMinor: principal,
          feeMinor: fee,
        );

    test('skipped rows are left out; extras add their principal and fee', () {
      final rows = [
        _inst(1, 400000, 10000, 2000).copyWith(paidMinor: 412000, status: InstallmentStatus.paid),
        _inst(2, 300000, 5000, 2000),
        // Dropped by the extra: its values stay on the row, but it is never paid.
        _inst(3, 300000, 5000, 2000).copyWith(status: InstallmentStatus.skipped),
      ];
      final r = LoanCharges.realCost(
        loan: _loan(closing: 35000, term: 3),
        installments: rows,
        payments: [
          payment('p1', LoanPaymentKind.installment, 400000),
          payment('p2', LoanPaymentKind.extra, 300000, fee: 9000),
        ],
      );
      expect(r!.totalToPayMinor, 35000 + 412000 + 307000 + 300000 + 9000);
      expect(r.receivedMinor, 965000);
    });

    test('without extras or skipped rows the total is unchanged', () {
      final rows = [_inst(1, 500000, 10000, 2000), _inst(2, 500000, 5000, 2000)];
      final r = LoanCharges.realCost(
        loan: _loan(closing: 35000),
        installments: rows,
        payments: [payment('p1', LoanPaymentKind.installment, 500000)],
      );
      expect(r!.totalToPayMinor, 1054000);
    });
  });
  group('closingCost', () {
    test('percent of the principal, half-even, within min and max', () {
      int cost(int principal, {int? min, int? max}) => LoanCharges.closingCost(
        principalMinor: principal,
        percentBp: 350,
        minMinor: min,
        maxMinor: max,
      );
      expect(cost(10000000, min: 300000, max: 600000), 350000);
      expect(cost(100000000, min: 300000, max: 600000), 600000);
      expect(cost(1000000, min: 300000, max: 600000), 300000);
      expect(cost(10000000), 350000);
      // 0.5 minor units rounds to even.
      expect(LoanCharges.closingCost(principalMinor: 5, percentBp: 1000), 0);
      expect(LoanCharges.closingCost(principalMinor: 15, percentBp: 1000), 2);
    });
  });
}
