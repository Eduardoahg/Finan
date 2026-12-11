import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// R24: a cross-currency loan movement with one side in the base currency
/// takes the other side's rate from the movement itself; with neither side
/// in the base, the loan-side rate is the account rate × the implicit rate.
void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  const e8 = 100000000;
  int rate(int num, int den) => divRoundHalfEven(BigInt.from(num), BigInt.from(den)).toInt();

  Future<List<TransactionRow>> live(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  int total(LoanInstallmentRow i) => i.principalMinor + i.interestMinor + i.feeMinor;

  test('payable USD disbursement into a DOP account needs no stored rate', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          currency: 'USD',
          principal: 10000,
          disbursement: true,
          disbursementAmount: 612345,
        ),
      ),
    );
    final t = (await live(loan.id)).single;
    expect(t.currencyCode, 'USD');
    expect(t.fxRateE8, rate(612345 * e8, 10000));
  });

  test('payable DOP loan paid from a USD account derives the USD rate', () async {
    final pay = await f.newAccount('USD');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor,
        ),
        paidOn: '2027-01-03',
        accountAmountMinor: 18000,
      ),
    );
    final expected = rate(total(inst) * e8, 18000);
    final txs = await live(loan.id);
    expect(txs, hasLength(2));
    expect(txs.every((t) => t.fxRateE8 == expected), isTrue);
  });

  test('USD loan, EUR account, DOP base: loan rate = EUR rate × implicit rate', () async {
    final pay = await f.newAccount('EUR');
    final loan = ok(
      await f.repo.create(
        f.draft(paymentAccountId: pay.id, currency: 'USD', direction: LoanDirection.receivable),
      ),
    );
    final inst = (await f.installments(loan.id)).first;
    const eurRate = 6500000000;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor,
        ),
        paidOn: '2027-01-03',
        accountAmountMinor: 9000,
        fxRateE8: eurRate,
      ),
    );
    final txs = await live(loan.id);
    final transfer = txs.singleWhere((t) => t.kind == 'transfer');
    expect(transfer.currencyCode, 'USD');
    // One rounding: 65 × 9000 / total (USD and EUR share exponent 2).
    expect(transfer.fxRateE8, rate(eurRate * 9000, total(inst)));
    expect(txs.singleWhere((t) => t.kind == 'income').fxRateE8, eurRate);
  });

  test('USD/EUR/DOP payable disbursement uses the stored EUR rate', () async {
    await f.addRate('2026-11-30', 6500000000, from: 'EUR');
    final pay = await f.newAccount('EUR');
    final loan = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          currency: 'USD',
          principal: 10000,
          disbursement: true,
          disbursementAmount: 9100,
        ),
      ),
    );
    final t = (await live(loan.id)).single;
    expect(t.fxRateE8, rate(6500000000 * 9100, 10000));
  });

  test('writeOff still needs a stored rate', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          currency: 'USD',
          direction: LoanDirection.receivable,
          rateBp: 0,
          method: InterestMethod.none,
        ),
      ),
    );
    final r = await f.repo.writeOff(loan.id);
    expect((r as Err<void>).failure, isA<ValidationFailure>());
  });
}
