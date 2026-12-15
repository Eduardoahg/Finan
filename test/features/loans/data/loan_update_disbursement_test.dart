import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

SplitParts _full(LoanInstallmentRow i) => (
  feeMinor: i.feeMinor,
  insuranceMinor: 0,
  interestMinor: i.interestMinor,
  principalMinor: i.principalMinor,
);

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<Loan> reload(String id) async => (await f.repo.watchLoan(id).first)!;

  Future<List<TransactionRow>> liveTxs(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  group('terms change after an undone payment', () {
    test('regenerates the schedule (soft-deleted payment no longer blocks)', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final first = (await f.installments(loan.id)).first;
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2027-01-02'));
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      tick();

      final r = await f.repo.update(
        f.draft(paymentAccountId: pay.id, rateBp: 2400).copyWith(id: loan.id),
      );

      expect(r, isA<Ok<Loan>>());
      final rows = await f.installments(loan.id);
      expect(rows, hasLength(12));
      expect(rows.every((i) => i.status == 'due' && i.paidMinor == 0), isTrue);
      // Same seq, same row: the schedule is rewritten in place.
      expect(rows.first.id, first.id);
      final tombstones = await f.db.select(f.db.loanPayments).get();
      expect(tombstones, hasLength(1));
      expect(tombstones.single.deletedAt, isNotNull);
      expect(tombstones.single.installmentId, first.id);
      expect(tombstones.single.syncState, 1);
    });
  });

  group('disbursement edits without term changes', () {
    test('switching it on records the transfer and zeroes the opening balance', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      expect((await f.accountRow(loan.accountId)).openingBalanceMinor, -120000);

      ok(
        await f.repo.update(
          f.draft(paymentAccountId: pay.id, disbursement: true).copyWith(id: loan.id),
        ),
      );

      final read = await reload(loan.id);
      expect(read.hasDisbursement, isTrue);
      expect(read.disbursementAccountAmountMinor, 120000);
      expect(read.remainingPrincipalMinor, 120000);
      expect((await f.accountRow(loan.accountId)).openingBalanceMinor, 0);
      final txs = await liveTxs(loan.id);
      expect(txs, hasLength(1));
      expect(txs.single.toAccountId, pay.id);
    });

    test('switching it off soft-deletes the transfer and restores the opening balance', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));

      ok(await f.repo.update(f.draft(paymentAccountId: pay.id).copyWith(id: loan.id)));

      final read = await reload(loan.id);
      expect(read.hasDisbursement, isFalse);
      expect(read.remainingPrincipalMinor, 120000);
      expect(await liveTxs(loan.id), isEmpty);
      expect((await f.accountRow(loan.accountId)).openingBalanceMinor, -120000);
    });

    test('changing the account-side amount rewrites the transfer', () async {
      await f.addRate('2026-11-30', 6000000000);
      final pay = await f.newAccount('DOP');
      final loan = ok(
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
      final before = (await liveTxs(loan.id)).single;

      ok(
        await f.repo.update(
          f
              .draft(
                paymentAccountId: pay.id,
                currency: 'USD',
                principal: 10000,
                disbursement: true,
                disbursementAmount: 610000,
              )
              .copyWith(id: loan.id),
        ),
      );

      expect((await reload(loan.id)).disbursementAccountAmountMinor, 610000);
      final txs = await liveTxs(loan.id);
      expect(txs, hasLength(1));
      expect(txs.single.id, before.id);
      expect(txs.single.toAmountMinor, 610000);
    });

    test('changing the payment account moves the transfer', () async {
      final pay = await f.newAccount('DOP');
      final other = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));

      ok(
        await f.repo.update(
          f.draft(paymentAccountId: other.id, disbursement: true).copyWith(id: loan.id),
        ),
      );

      final txs = await liveTxs(loan.id);
      expect(txs, hasLength(1));
      expect(txs.single.toAccountId, other.id);
      expect((await reload(loan.id)).paymentAccountId, other.id);
    });

    test('with payments: toggling or re-amounting it is locked', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
      final first = (await f.installments(loan.id)).first;
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2027-01-02'));

      final off = await f.repo.update(f.draft(paymentAccountId: pay.id).copyWith(id: loan.id));
      expect(off, isA<Err<Loan>>());
      final failure = (off as Err<Loan>).failure;
      expect(failure, isA<ValidationFailure>());
      expect((failure as ValidationFailure).fieldErrors.keys, contains('terms'));
      expect((await reload(loan.id)).hasDisbursement, isTrue);
    });

    test('with payments: a payment-account change keeps the historical transfer', () async {
      final pay = await f.newAccount('DOP');
      final other = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
      final first = (await f.installments(loan.id)).first;
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2027-01-02'));
      final disbursementBefore = (await f.allTransactions()).firstWhere(
        (t) => t.toAccountId == pay.id && t.accountId == loan.accountId,
      );

      ok(
        await f.repo.update(
          f.draft(paymentAccountId: other.id, disbursement: true).copyWith(id: loan.id),
        ),
      );

      final after = (await f.allTransactions()).firstWhere((t) => t.id == disbursementBefore.id);
      expect(after.toAccountId, pay.id);
      expect(after.deletedAt, isNull);
      expect((await reload(loan.id)).paymentAccountId, other.id);
    });
  });
}
