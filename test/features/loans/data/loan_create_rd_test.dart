import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

void main() {
  late LoanFixture f;

  // Fixture clock: 2026-12-10.
  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  Future<Account> savings(String currency) async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: 'Ahorro',
        type: AccountType.savings,
        currencyCode: currency,
        openingBalanceMinor: 1000000,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  const life = LoanInsuranceDraft(
    kind: InsuranceKind.life,
    label: 'Vida',
    amountMinor: 150000,
    effectiveOn: '2026-12-01',
  );

  test('french loan: every installment carries the life insurance', () async {
    final loan = ok(await f.repo.create(f.draft().copyWith(insurances: [life])));
    final rows = await f.installments(loan.id);
    expect(rows, hasLength(12));
    expect(rows.every((r) => r.insuranceMinor == 150000), isTrue);
    final stored = await f.repo.watchInsurances(loan.id).first;
    expect(stored, hasLength(1));
    expect(stored.single.amountMinor, 150000);
    expect(stored.single.kind, InsuranceKind.life);
    expect(stored.single.endsOn, isNull);
  });

  test('closing cost: expense on the payment account plus a closingCost payment', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(closingCostMinor: 35000)),
    );
    expect(loan.closingCostMinor, 35000);
    final txs = await f.allTransactions();
    expect(txs, hasLength(1));
    final t = txs.single;
    expect(t.kind, 'expense');
    expect(t.amountMinor, 35000);
    expect(t.accountId, pay.id);
    expect(t.occurredOn, '2026-12-01');
    expect(t.loanId, loan.id);
    final cat = await (f.db.select(
      f.db.categories,
    )..where((c) => c.id.equals(t.categoryId!))).getSingle();
    expect(cat.name, 'Intereses y comisiones');
    expect(cat.kind, 'expense');

    final payments = await f.db.select(f.db.loanPayments).get();
    expect(payments, hasLength(1));
    expect(payments.single.kind, 'closingCost');
    expect(payments.single.feeTxId, t.id);
    expect(payments.single.feeMinor, 35000);
    expect(payments.single.paidOn, '2026-12-01');

    expect((await f.accountRow(pay.id)).openingBalanceMinor, 0);
    final bal = await f.accounts.watchAccount(pay.id).first;
    expect(bal!.balanceMinor, -35000);
  });

  test('interest-only: rows through today + 90 days, interest each', () async {
    final loan = ok(
      await f.repo.create(
        f.draft(
          principal: 1000000,
          rateBp: 24000,
          method: InterestMethod.interestOnly,
          termCount: null,
        ),
      ),
    );
    expect(loan.termCount, isNull);
    final rows = await f.installments(loan.id);
    expect(rows.map((r) => r.dueOn), ['2027-01-01', '2027-02-01', '2027-03-01']);
    expect(rows.map((r) => r.seq), [1, 2, 3]);
    expect(rows.every((r) => r.interestMinor == 200000 && r.principalMinor == 0), isTrue);
  });

  test('interest-only far in the past still creates rows up to today + 90', () async {
    final loan = ok(
      await f.repo.create(
        f.draft(
          principal: 1000000,
          rateBp: 24000,
          method: InterestMethod.interestOnly,
          termCount: null,
          startOn: '2026-06-01',
        ),
      ),
    );
    final rows = await f.installments(loan.id);
    expect(rows.first.dueOn, '2026-07-01');
    expect(rows.last.dueOn, '2027-03-01');
    expect(rows, hasLength(9));
  });

  test('guarantee commits the savings account until the loan is paid', () async {
    final acc = await savings('DOP');
    final loan = ok(
      await f.repo.create(f.draft().copyWith(guarantees: [guaranteeFor(acc.id, 500000)])),
    );
    expect(await f.repo.watchCommittedByAccount().first, {acc.id: 500000});
    final stored = await f.repo.watchGuarantees(loan.id).first;
    expect(stored.single.accountId, acc.id);

    await (f.db.update(
      f.db.loans,
    )..where((l) => l.id.equals(loan.id))).write(const LoansCompanion(status: Value('paid')));
    expect(await f.repo.watchCommittedByAccount().first, isEmpty);
  });

  test('guarantee on a non-savings or missing account is rejected', () async {
    final checking = await f.newAccount('DOP');
    for (final id in [checking.id, 'nope']) {
      final r = await f.repo.create(f.draft().copyWith(guarantees: [guaranteeFor(id, 100)]));
      expect(r, isA<Err<Loan>>());
      final failure = (r as Err<Loan>).failure as ValidationFailure;
      expect(failure.fieldErrors.keys, contains('guarantees'));
    }
    expect(await f.db.select(f.db.loans).get(), isEmpty);
  });

  test('update with payments changes late fee, penalty, collateral and notes', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    await f.addPayment(loan.id, 'installment');
    final updated = ok(
      await f.repo.update(
        f
            .draft(paymentAccountId: pay.id)
            .copyWith(
              id: loan.id,
              notes: 'nota',
              lateFeeKind: LateFeeKind.percent,
              lateFeeBp: 500,
              lateGraceDays: 3,
              prepayPenaltyBp: 200,
              prepayPenaltyMonths: 12,
              collateralKind: CollateralKind.vehicle,
              collateralNote: 'Carro',
            ),
      ),
    );
    expect(updated.notes, 'nota');
    expect(updated.lateFeeKind, LateFeeKind.percent);
    expect(updated.lateFeeBp, 500);
    expect(updated.lateGraceDays, 3);
    expect(updated.prepayPenaltyBp, 200);
    expect(updated.prepayPenaltyMonths, 12);
    expect(updated.collateralKind, CollateralKind.vehicle);
    expect(updated.collateralNote, 'Carro');
  });

  test('update replaces the guarantees even with payments', () async {
    final a = await savings('DOP');
    final b = await savings('DOP');
    final loan = ok(
      await f.repo.create(f.draft().copyWith(guarantees: [guaranteeFor(a.id, 500000)])),
    );
    await f.addPayment(loan.id, 'installment');
    ok(
      await f.repo.update(
        f.draft().copyWith(id: loan.id, guarantees: [guaranteeFor(b.id, 300000)]),
      ),
    );
    expect(await f.repo.watchCommittedByAccount().first, {b.id: 300000});
  });

  test('update rejects changing the closing cost', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(closingCostMinor: 35000)),
    );
    final r = await f.repo.update(
      f.draft(paymentAccountId: pay.id).copyWith(id: loan.id, closingCostMinor: 40000),
    );
    expect(r, isA<Err<Loan>>());
    expect(
      ((r as Err<Loan>).failure as ValidationFailure).fieldErrors.keys,
      contains('closingCost'),
    );
  });

  test('update can move the payment account to another currency with a closing cost', () async {
    final pay = await f.newAccount('DOP');
    final usd = await f.newAccount('USD');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(closingCostMinor: 35000)),
    );
    ok(
      await f.repo.update(
        f.draft(paymentAccountId: usd.id).copyWith(id: loan.id, closingCostMinor: 35000),
      ),
    );
    final txs = await f.allTransactions();
    expect(txs, hasLength(1));
    expect(txs.single.accountId, pay.id);
    expect(txs.single.amountMinor, 35000);
    expect(txs.single.deletedAt, isNull);
  });

  test('update without payments rewrites insurance on the installments', () async {
    final loan = ok(await f.repo.create(f.draft().copyWith(insurances: [life])));
    ok(
      await f.repo.update(
        f.draft().copyWith(id: loan.id, insurances: [life.copyWith(amountMinor: 90000)]),
      ),
    );
    final rows = await f.installments(loan.id);
    expect(rows.every((r) => r.insuranceMinor == 90000), isTrue);
    final stored = await f.repo.watchInsurances(loan.id).first;
    expect(stored.single.amountMinor, 90000);
  });

  test('a failure midway leaves no rows (single transaction)', () async {
    // USD loan paid from a USD account, base DOP and no USD rate: the closing
    // cost expense (the last write) cannot be priced.
    final pay = await f.newAccount('USD');
    final acc = await savings('DOP');
    final r = await f.repo.create(
      f
          .draft(currency: 'USD', paymentAccountId: pay.id)
          .copyWith(
            closingCostMinor: 3500,
            insurances: [life],
            guarantees: [guaranteeFor(acc.id, 1000)],
          ),
    );
    expect(r, isA<Err<Loan>>());
    expect(((r as Err<Loan>).failure as ValidationFailure).fieldErrors.keys, contains('fxRate'));
    expect(await f.db.select(f.db.loans).get(), isEmpty);
    expect(await f.db.select(f.db.loanInstallments).get(), isEmpty);
    expect(await f.db.select(f.db.loanInsurances).get(), isEmpty);
    expect(await f.db.select(f.db.loanGuarantees).get(), isEmpty);
    expect(await f.db.select(f.db.loanPayments).get(), isEmpty);
    expect(await f.allTransactions(), isEmpty);
    final loanAccounts = await (f.db.select(
      f.db.accounts,
    )..where((a) => a.type.isIn(const ['loanPayable', 'loanReceivable']))).get();
    expect(loanAccounts, isEmpty);
  });
}

LoanGuaranteeDraft guaranteeFor(String accountId, int amountMinor) =>
    LoanGuaranteeDraft(accountId: accountId, amountMinor: amountMinor);
