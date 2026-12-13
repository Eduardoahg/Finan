import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/data/card_charges_category.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

SplitParts _full(LoanInstallmentRow i) => (
  feeMinor: 0,
  insuranceMinor: 0,
  interestMinor: i.interestMinor,
  principalMinor: i.principalMinor,
);

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<Account> newCard({String currency = 'DOP'}) async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: currency,
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        statementDay: 15,
        paymentDueDay: 5,
      ),
    ),
  );

  Future<String> newCategory(String name) async {
    final id = 'cat-$name';
    await f.db
        .into(f.db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            createdAt: 1,
            updatedAt: 1,
            kind: 'expense',
            name: name,
          ),
        );
    return id;
  }

  LoanDraft plan(
    String cardId, {
    String currency = 'DOP',
    CardPlanKind kind = CardPlanKind.installmentPurchase,
    String? categoryId,
    String? disbursementAccountId,
    String name = 'Plan',
  }) => LoanDraft(
    name: name,
    direction: LoanDirection.payable,
    currencyCode: currency,
    principalMinor: 120000,
    interestRateBp: 2400,
    interestMethod: InterestMethod.french,
    termCount: 6,
    frequency: LoanFrequency.monthly,
    startOn: '2026-12-01',
    paymentAccountId: cardId,
    cardAccountId: cardId,
    cardPlanKind: kind,
    disbursementAccountId: disbursementAccountId,
    purchaseCategoryId: categoryId,
  );

  Future<Loan> newPlan() async {
    final card = await newCard();
    final cat = await newCategory('Electrónica');
    return ok(await f.repo.create(plan(card.id, categoryId: cat)));
  }

  Future<List<LoanInstallmentRow>> rows(String id) => f.installments(id);

  Future<List<TransactionRow>> liveTxs(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  test('posts all overdue installments once after months closed', () async {
    final loan = await newPlan();
    final all = await rows(loan.id);
    // Four of the six rows are due on or before this day.
    final today = all[3].dueOn;
    tick();

    expect(await f.repo.postDueCardPlanInstallments(today: today), 4);
    final after = await rows(loan.id);
    expect(after.take(4).map((r) => r.status), everyElement('paid'));
    expect(after.skip(4).map((r) => r.status), everyElement('due'));
    expect(after.take(4).map((r) => r.paidMinor), [
      for (final r in all.take(4)) r.principalMinor + r.interestMinor,
    ]);
    final txCount = (await liveTxs(loan.id)).length;

    // Second run: nothing new, nothing duplicated.
    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: today), 0);
    expect((await liveTxs(loan.id)).length, txCount);
    final payments = await (f.db.select(
      f.db.loanPayments,
    )..where((p) => p.loanId.equals(loan.id) & p.deletedAt.isNull())).get();
    expect(payments.where((p) => p.kind == 'installment'), hasLength(4));
    // Each row is posted on its own due date.
    expect(payments.where((p) => p.kind == 'installment').map((p) => p.paidOn).toSet(), {
      for (final r in all.take(4)) r.dueOn,
    });
  });

  test('does not post future installments', () async {
    final loan = await newPlan();
    final all = await rows(loan.id);
    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: '2026-12-31'), 0);
    expect(await f.repo.postDueCardPlanInstallments(today: all.first.dueOn), 1);
    expect((await rows(loan.id)).where((r) => r.status == 'paid'), hasLength(1));
  });

  test('undone installment is not posted again', () async {
    final loan = await newPlan();
    final all = await rows(loan.id);
    final today = all[1].dueOn;
    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: today), 2);

    tick();
    ok(await f.repo.deleteLastPayment(loan.id));
    final undone = (await rows(loan.id))[1];
    expect(undone.status, 'due');
    expect(undone.autoPostSkipped, isTrue);

    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: today), 0);
    expect((await rows(loan.id))[1].status, 'due');
    // A later due date does not jump over the skipped row either.
    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: all[3].dueOn), 0);
    expect((await rows(loan.id))[2].status, 'due');
  });

  test('manual pay of a skipped installment clears the flag', () async {
    final loan = await newPlan();
    final all = await rows(loan.id);
    tick();
    await f.repo.postDueCardPlanInstallments(today: all.first.dueOn);
    tick();
    ok(await f.repo.deleteLastPayment(loan.id));
    expect((await rows(loan.id)).first.autoPostSkipped, isTrue);

    tick();
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: _full((await rows(loan.id)).first),
        paidOn: all.first.dueOn,
      ),
    );
    final first = (await rows(loan.id)).first;
    expect(first.status, 'paid');
    expect(first.autoPostSkipped, isFalse);
    // The next due row posts again.
    tick();
    expect(await f.repo.postDueCardPlanInstallments(today: all[1].dueOn), 1);
  });

  test('interest goes to the card charges category and capital is a transfer', () async {
    final loan = await newPlan();
    final all = await rows(loan.id);
    tick();
    await f.repo.postDueCardPlanInstallments(today: all.first.dueOn);

    final txs = (await liveTxs(loan.id)).where((t) => t.occurredOn == all.first.dueOn).toList();
    final transfer = txs.singleWhere((t) => t.kind == 'transfer');
    expect(transfer.accountId, loan.cardAccountId);
    expect(transfer.toAccountId, loan.accountId);
    expect(transfer.amountMinor, all.first.principalMinor);
    final expense = txs.singleWhere((t) => t.kind == 'expense');
    expect(expense.accountId, loan.cardAccountId);
    expect(expense.amountMinor, all.first.interestMinor);
    expect(expense.categoryId, await CardChargesCategory.find(f.db));
    expect(expense.categoryId, isNotNull);
  });

  test('ignores non-card loans and closed plans', () async {
    final bank = await f.newAccount('DOP');
    ok(await f.repo.create(f.draft(paymentAccountId: bank.id)));
    expect(await f.repo.postDueCardPlanInstallments(today: '2030-01-01'), 0);
    expect(await f.allTransactions(), isEmpty);
  });

  test('purchase edit that keeps amount, date and currency keeps the stored rate', () async {
    await f.addRate('2026-11-01', 58 * 100000000);
    final card = await newCard(currency: 'USD');
    final cat = await newCategory('Electrónica');
    final other = await newCategory('Hogar');
    final created = ok(await f.repo.create(plan(card.id, currency: 'USD', categoryId: cat)));
    final before = (await liveTxs(created.id)).single;
    expect(before.fxRateE8, 58 * 100000000);

    // The rate saved for the purchase date is corrected afterwards.
    await (f.db.update(f.db.exchangeRates)..where((r) => r.effectiveOn.equals('2026-12-01'))).write(
      const ExchangeRatesCompanion(rateE8: Value(60 * 100000000)),
    );
    tick();
    ok(
      await f.repo.update(
        plan(card.id, currency: 'USD', categoryId: other, name: 'Renamed').copyWith(id: created.id),
      ),
    );
    final after = (await liveTxs(created.id)).single;
    expect(after.id, before.id);
    expect(after.categoryId, other);
    expect(after.description, 'Renamed');
    expect(after.fxRateE8, before.fxRateE8);
    expect(after.baseAmountMinor, before.baseAmountMinor);
  });
}
