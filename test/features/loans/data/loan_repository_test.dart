import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  test('french payable with disbursement', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(paymentAccountId: pay.id, disbursement: true, counterparty: 'Banco'),
      ),
    );
    expect(loan.remainingPrincipalMinor, 120000);
    expect(loan.counterpartyName, 'Banco');
    final hidden = await f.accountRow(loan.accountId);
    expect(hidden.type, 'loanPayable');
    expect(hidden.currencyCode, 'DOP');
    expect(hidden.name, 'Préstamo');
    expect(hidden.openingBalanceMinor, 0);

    final txs = await f.allTransactions();
    expect(txs, hasLength(1));
    final t = txs.single;
    expect(t.kind, 'transfer');
    expect(t.loanId, loan.id);
    expect(t.occurredOn, '2026-12-01');
    expect(t.accountId, hidden.id);
    expect(t.toAccountId, pay.id);
    expect(t.amountMinor, 120000);

    final inst = await f.installments(loan.id);
    expect(inst, hasLength(12));
    expect(inst.every((i) => i.status == 'due' && i.paidMinor == 0 && i.feeMinor == 0), isTrue);
    expect(inst.first.dueOn, '2027-01-01');

    final balances = await f.accounts.watchAccount(loan.accountId).first;
    expect(balances!.balanceMinor, -120000);
    final payBal = await f.accounts.watchAccount(pay.id).first;
    expect(payBal!.balanceMinor, 120000);
  });

  test('receivable with disbursement goes payment account to loan account', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          direction: LoanDirection.receivable,
          disbursement: true,
          method: InterestMethod.none,
          rateBp: 0,
        ),
      ),
    );
    final hidden = await f.accountRow(loan.accountId);
    expect(hidden.type, 'loanReceivable');
    final t = (await f.allTransactions()).single;
    expect(t.accountId, pay.id);
    expect(t.toAccountId, hidden.id);
    expect(loan.remainingPrincipalMinor, 120000);
  });

  test('cross-currency disbursement uses the stated account amount', () async {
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
    final t = (await f.allTransactions()).single;
    expect(t.amountMinor, 10000);
    expect(t.currencyCode, 'USD');
    expect(t.toAmountMinor, 600000);
    expect(t.fxRateE8, 6000000000);
    expect(loan.remainingPrincipalMinor, 10000);

    final recv = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          currency: 'USD',
          principal: 10000,
          direction: LoanDirection.receivable,
          disbursement: true,
          disbursementAmount: 600000,
          name: 'Me deben',
        ),
      ),
    );
    final txs = await f.allTransactions();
    final t2 = txs.firstWhere((x) => x.loanId == recv.id);
    expect(t2.accountId, pay.id);
    expect(t2.amountMinor, 600000);
    expect(t2.toAmountMinor, 10000);
  });

  test('missing rate for a foreign source account writes nothing', () async {
    // Neither side is the base (DOP): the account rate must be known (R24).
    final pay = await f.newAccount('EUR');
    final r = await f.repo.create(
      f.draft(
        paymentAccountId: pay.id,
        currency: 'USD',
        principal: 10000,
        disbursement: true,
        disbursementAmount: 600000,
      ),
    );
    expect(r, isA<Err<Loan>>());
    final failure = (r as Err<Loan>).failure as ValidationFailure;
    expect(failure.fieldErrors.keys, contains('fxRate'));
    expect(await f.db.select(f.db.loans).get(), isEmpty);
    expect(await f.db.select(f.db.loanInstallments).get(), isEmpty);
    expect(await f.allTransactions(), isEmpty);
    expect(await f.db.select(f.db.accounts).get(), hasLength(1));
  });

  test('no disbursement: opening balance carries the principal', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    expect((await f.accountRow(loan.accountId)).openingBalanceMinor, -120000);
    expect((await f.accountRow(loan.accountId)).openingDate, '2026-12-01');
    expect(await f.allTransactions(), isEmpty);
    expect(loan.remainingPrincipalMinor, 120000);

    final recv = ok(await f.repo.create(f.draft(direction: LoanDirection.receivable, name: 'B')));
    expect((await f.accountRow(recv.accountId)).openingBalanceMinor, 120000);
  });

  test('already running loan marks the first installments paid', () async {
    final loan = ok(await f.repo.create(f.draft(alreadyPaid: 3)));
    final plan = Amortization.plan(
      principalMinor: 120000,
      rateBp: 1200,
      method: InterestMethod.french,
      frequency: LoanFrequency.monthly,
      termCount: 12,
      firstDueOn: '2027-01-01',
    );
    final inst = await f.installments(loan.id);
    expect(inst, hasLength(12));
    for (var i = 0; i < 12; i++) {
      expect(inst[i].status, i < 3 ? 'paid' : 'due');
      expect(inst[i].paidMinor, i < 3 ? plan[i].principalMinor + plan[i].interestMinor : 0);
    }
    final expected = Amortization.remainingAfter(plan, 3);
    expect((await f.accountRow(loan.accountId)).openingBalanceMinor, -expected);
    expect(loan.remainingPrincipalMinor, expected);
    expect(await f.allTransactions(), isEmpty);
    expect(await f.db.select(f.db.loanPayments).get(), isEmpty);
  });

  test('open-ended loan has no installments', () async {
    final loan = ok(
      await f.repo.create(f.draft(termCount: null, method: InterestMethod.none, rateBp: 0)),
    );
    expect(await f.installments(loan.id), isEmpty);
  });

  test('invalid draft writes nothing', () async {
    final r = await f.repo.create(f.draft(principal: 0));
    expect(r, isA<Err<Loan>>());
    expect(((r as Err<Loan>).failure as ValidationFailure).fieldErrors.keys, contains('principal'));
    expect(await f.db.select(f.db.loans).get(), isEmpty);
    expect(await f.db.select(f.db.accounts).get(), isEmpty);
  });

  test('update changes name and payment account freely', () async {
    final a = await f.newAccount('DOP');
    final b = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: a.id)));
    await f.addPayment(loan.id, 'installment');
    final updated = ok(
      await f.repo.update(
        f.draft(paymentAccountId: b.id, name: 'Nuevo', counterparty: 'Ana').copyWith(id: loan.id),
      ),
    );
    expect(updated.name, 'Nuevo');
    expect(updated.paymentAccountId, b.id);
    expect(updated.counterpartyName, 'Ana');
    expect((await f.accountRow(loan.accountId)).name, 'Nuevo');
  });

  test('update rejects term changes once payments exist', () async {
    final loan = ok(await f.repo.create(f.draft()));
    await f.addPayment(loan.id, 'extra');
    final r = await f.repo.update(f.draft(principal: 99000).copyWith(id: loan.id));
    expect(((r as Err<Loan>).failure as ValidationFailure).fieldErrors.keys, contains('terms'));
    expect((await f.installments(loan.id)), hasLength(12));
  });

  test('update without payments regenerates installments and opening balance', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft()));
    final updated = ok(
      await f.repo.update(
        f
            .draft(
              principal: 60000,
              termCount: 6,
              method: InterestMethod.none,
              rateBp: 0,
              paymentAccountId: pay.id,
            )
            .copyWith(id: loan.id),
      ),
    );
    expect(updated.principalMinor, 60000);
    final rows = await f.installments(loan.id);
    expect(rows.where((r) => r.deletedAt == null), hasLength(6));
    expect(rows.where((r) => r.deletedAt != null), hasLength(6));
    expect((await f.accountRow(loan.accountId)).openingBalanceMinor, -60000);
    expect(updated.remainingPrincipalMinor, 60000);
  });

  test('update of a missing loan is not found', () async {
    final r = await f.repo.update(f.draft().copyWith(id: 'nope'));
    expect((r as Err<Loan>).failure, isA<NotFoundFailure>());
  });

  test('delete soft-deletes everything in one go', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
    await f.addPayment(loan.id, 'installment');
    ok(await f.repo.delete(loan.id));

    expect((await f.db.select(f.db.loans).get()).single.deletedAt, isNotNull);
    expect(
      (await f.db.select(f.db.loanInstallments).get()).every((i) => i.deletedAt != null),
      isTrue,
    );
    expect((await f.db.select(f.db.loanPayments).get()).single.deletedAt, isNotNull);
    expect((await f.allTransactions()).single.deletedAt, isNotNull);
    expect((await f.accountRow(loan.accountId)).deletedAt, isNotNull);
    expect((await f.accountRow(pay.id)).deletedAt, isNull);
    expect(await f.repo.watchLoans().first, isEmpty);

    final again = await f.repo.delete(loan.id);
    expect((again as Err<void>).failure, isA<NotFoundFailure>());
  });

  test('loan accounts are hidden unless requested', () async {
    final loan = ok(await f.repo.create(f.draft()));
    final visible = await f.accounts.watchAccounts().first;
    expect(visible.any((a) => a.account.id == loan.accountId), isFalse);
    final all = await f.accounts.watchAccounts(includeLoanAccounts: true).first;
    expect(all.any((a) => a.account.type == AccountType.loanPayable), isTrue);
  });

  test('watchers expose installments and open installments', () async {
    final loan = ok(await f.repo.create(f.draft(alreadyPaid: 2)));
    expect((await f.repo.watchInstallments(loan.id).first), hasLength(12));
    final open = await f.repo.watchOpenInstallments().first;
    expect(open, hasLength(10));
    expect(open.first.$2.seq, 3);
    expect(open.first.$1.id, loan.id);
    expect(await f.repo.watchPayments(loan.id).first, isEmpty);
    expect((await f.repo.watchLoan(loan.id).first)!.id, loan.id);
  });

  test('update that fails on a missing rate commits nothing', () async {
    // Neither side is the base: a EUR rate exists on 11-30 only (R24).
    await f.addRate('2026-11-30', 6500000000, from: 'EUR');
    final pay = await f.newAccount('EUR');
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
    final r = await f.repo.update(
      f
          .draft(
            paymentAccountId: pay.id,
            currency: 'USD',
            principal: 20000,
            disbursement: true,
            disbursementAmount: 1200000,
            startOn: '2026-11-01',
            counterparty: 'Nueva',
            name: 'Cambiado',
          )
          .copyWith(id: loan.id),
    );
    expect(((r as Err<Loan>).failure as ValidationFailure).fieldErrors.keys, contains('fxRate'));
    expect(await f.db.select(f.db.counterparties).get(), isEmpty);
    final row = await f.db.select(f.db.loans).getSingle();
    expect(row.principalMinor, 10000);
    expect(row.name, 'Préstamo');
    expect((await f.allTransactions()).single.amountMinor, 10000);
    expect(await f.installments(loan.id), hasLength(12));
  });

  test('update keeps installments paid at creation', () async {
    final loan = ok(await f.repo.create(f.draft(alreadyPaid: 3)));
    final updated = ok(
      await f.repo.update(f.draft(rateBp: 2400, alreadyPaid: 0).copyWith(id: loan.id)),
    );
    final inst = await f.installments(loan.id);
    expect(inst.where((i) => i.status == 'paid'), hasLength(3));
    final plan = Amortization.plan(
      principalMinor: 120000,
      rateBp: 2400,
      method: InterestMethod.french,
      frequency: LoanFrequency.monthly,
      termCount: 12,
      firstDueOn: '2027-01-01',
    );
    expect(updated.remainingPrincipalMinor, Amortization.remainingAfter(plan, 3));
    expect(inst[2].paidMinor, plan[2].principalMinor + plan[2].interestMinor);
  });
}
