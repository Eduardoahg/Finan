import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  test('Loan exposes the stored disbursement (same currency)', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
    final read = (await f.repo.watchLoan(loan.id).first)!;
    expect(read.hasDisbursement, isTrue);
    expect(read.disbursementAccountAmountMinor, 120000);
  });

  test('Loan exposes the payment-account amount (cross currency, both directions)', () async {
    await f.addRate('2026-11-30', 6000000000);
    final pay = await f.newAccount('DOP');
    final payable = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          currency: 'USD',
          principal: 10000,
          disbursement: true,
          disbursementAmount: 600000,
        ),
      ),
    );
    final receivable = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          direction: LoanDirection.receivable,
          currency: 'USD',
          principal: 10000,
          disbursement: true,
          disbursementAmount: 600000,
          name: 'Amigo',
        ),
      ),
    );
    for (final id in [payable.id, receivable.id]) {
      final read = (await f.repo.watchLoan(id).first)!;
      expect(read.hasDisbursement, isTrue);
      expect(read.disbursementAccountAmountMinor, 600000);
    }
  });

  test('without disbursement the facts are empty; a payment is not a disbursement', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final read = (await f.repo.watchLoan(loan.id).first)!;
    expect(read.hasDisbursement, isFalse);
    expect(read.disbursementAccountAmountMinor, isNull);
  });
}
