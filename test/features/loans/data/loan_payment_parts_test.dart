import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

Map<String, String> _fieldErrors<T>(Result<T> r) => switch (r) {
  Err(failure: ValidationFailure(:final fieldErrors)) => fieldErrors,
  _ => throw StateError('Expected ValidationFailure, got $r'),
};

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  Future<List<LoanPaymentRow>> payments(String loanId) =>
      (f.db.select(f.db.loanPayments)..where((p) => p.loanId.equals(loanId))).get();

  test('payInstallment bounds each part by what is left of it', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    expect(inst.interestMinor, greaterThan(0));

    // Same total as the installment, but principal above its own remaining:
    // it would mark the row paid while principal is still owed.
    final shifted = await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        interestMinor: 0,
        principalMinor: inst.principalMinor + inst.interestMinor,
      ),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(shifted), contains('amount'));

    final interestTooHigh = await f.repo.payInstallment(
      loan.id,
      parts: (feeMinor: 0, interestMinor: inst.interestMinor + 1, principalMinor: 0),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(interestTooHigh), contains('amount'));

    final feeTooHigh = await f.repo.payInstallment(
      loan.id,
      parts: (feeMinor: 1, interestMinor: 0, principalMinor: 0),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(feeTooHigh), contains('amount'));
    expect(await payments(loan.id), isEmpty);

    // After paying the interest, only principal is left on the row.
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, interestMinor: inst.interestMinor, principalMinor: 0),
        paidOn: '2027-01-03',
      ),
    );
    final again = await f.repo.payInstallment(
      loan.id,
      parts: (feeMinor: 0, interestMinor: 1, principalMinor: inst.principalMinor - 1),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(again), contains('amount'));
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, interestMinor: 0, principalMinor: inst.principalMinor),
        paidOn: '2027-01-03',
      ),
    );
    expect((await f.installments(loan.id)).first.status, 'paid');
  });
}
