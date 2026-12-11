import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_due_alerts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 10, 15);

  Loan loan(String id, {LoanStatus status = LoanStatus.active}) => Loan(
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
  );

  LoanInstallment inst(String loanId, String dueOn) => LoanInstallment(
    id: 'i-$loanId',
    loanId: loanId,
    seq: 1,
    dueOn: dueOn,
    principalMinor: 1000,
    interestMinor: 0,
    status: InstallmentStatus.due,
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
}
