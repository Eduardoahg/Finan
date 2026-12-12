import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_due_alerts.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 10, 15);

  Loan loan(
    String id, {
    LoanStatus status = LoanStatus.active,
    LateFeeKind lateFeeKind = LateFeeKind.none,
    int lateFeeBp = 0,
    int lateGraceDays = 0,
  }) => Loan(
    id: id,
    name: id,
    direction: LoanDirection.payable,
    accountId: 'a',
    principalMinor: 100000,
    currencyCode: 'DOP',
    interestRateBp: 0,
    interestMethod: InterestMethod.none,
    startOn: '2026-01-01',
    frequency: LoanFrequency.monthly,
    status: status,
    remainingPrincipalMinor: 100000,
    lateFeeKind: lateFeeKind,
    lateFeeBp: lateFeeBp,
    lateGraceDays: lateGraceDays,
  );

  LoanInstallment inst(
    String loanId,
    String dueOn, {
    int principal = 1000,
    int interest = 0,
    int insurance = 0,
    int paid = 0,
  }) => LoanInstallment(
    id: 'i-$loanId',
    loanId: loanId,
    seq: 1,
    dueOn: dueOn,
    principalMinor: principal,
    interestMinor: interest,
    insuranceMinor: insurance,
    paidMinor: paid,
    status: paid > 0 ? InstallmentStatus.partial : InstallmentStatus.due,
  );

  List<String> ids(List<(Loan, LoanInstallment)> open) =>
      LoanDueAlerts.select(open, today).map((a) => a.loan.id).toList();

  test('threshold is 5 days', () => expect(LoanDueAlerts.alertDays, 5));

  test('5 days alerts, 6 days does not', () {
    expect(ids([(loan('a'), inst('a', '2026-12-15'))]), ['a']);
    expect(ids([(loan('a'), inst('a', '2026-12-16'))]), isEmpty);
  });

  test('days: today 0, overdue negative', () {
    final r = LoanDueAlerts.select([
      (loan('a'), inst('a', '2026-12-10')),
      (loan('b'), inst('b', '2026-12-01')),
    ], today);
    expect(r.map((a) => (a.loan.id, a.days)), [('b', -9), ('a', 0)]);
  });

  test('inactive loans and malformed dates are skipped', () {
    expect(
      ids([
        (loan('a', status: LoanStatus.paid), inst('a', '2026-12-11')),
        (loan('b', status: LoanStatus.writtenOff), inst('b', '2026-12-11')),
        (loan('c'), inst('c', 'garbage')),
      ]),
      isEmpty,
    );
  });

  test('nearest first and capped at 3', () {
    expect(
      ids([
        (loan('d'), inst('d', '2026-12-14')),
        (loan('a'), inst('a', '2026-12-11')),
        (loan('c'), inst('c', '2026-12-13')),
        (loan('b'), inst('b', '2026-12-12')),
      ]),
      ['a', 'b', 'c'],
    );
  });

  group('accruing late fee', () {
    // Today is 2026-12-10: due 2026-11-30 is 10 days late.
    Loan feeLoan() => loan('a', lateFeeKind: LateFeeKind.percent, lateFeeBp: 500, lateGraceDays: 5);
    int? fee(Loan l, LoanInstallment i, {Map<String, SplitParts> recorded = const {}}) =>
        LoanDueAlerts.select([(l, i)], today, recorded: recorded).single.accruingLateFeeMinor;

    test('10 days late, 500 bp, grace 5: 5% of the pending total incl. insurance', () {
      final i = inst('a', '2026-11-30', principal: 10000, interest: 2000, insurance: 1500);
      expect(fee(feeLoan(), i), 675);
    });

    test('pending excludes what is already paid', () {
      final i = inst(
        'a',
        '2026-11-30',
        principal: 10000,
        interest: 2000,
        insurance: 1500,
        paid: 3500,
      );
      expect(fee(feeLoan(), i), 500);
    });

    test('within grace the fee is 0, not null', () {
      expect(fee(feeLoan(), inst('a', '2026-12-07', principal: 10000)), 0);
    });

    test('not yet due: 0', () {
      expect(fee(feeLoan(), inst('a', '2026-12-12', principal: 10000)), 0);
    });

    test('no late fee configured: null', () {
      expect(fee(loan('a'), inst('a', '2026-11-30', principal: 10000)), isNull);
    });

    test('fee already charged on the installment is subtracted', () {
      final i = inst('a', '2026-11-30', principal: 10000);
      final charged = <String, SplitParts>{
        'i-a': (feeMinor: 200, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
      };
      expect(fee(feeLoan(), i, recorded: charged), 300);
    });
  });
}
