import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/data/card_charges_category.dart';
import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_due_alerts.dart';
import 'package:finan_app/features/loans/domain/loan_notice_builder.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

class _Texts implements LoanNoticeTexts {
  @override
  String installmentSoonTitle() => 'SOON';
  @override
  String installmentTodayTitle() => 'TODAY';
  @override
  String installmentBody(String loanName, String date) => '$loanName|$date';
  @override
  String cardSoonTitle() => 'CARD';
  @override
  String cardTodayTitle() => 'CARDTODAY';
  @override
  String cardBody(String cardName, String date) => '$cardName|$date';
}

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

  Future<Account> newCard() async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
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

  LoanDraft plan({
    required String cardId,
    required CardPlanKind kind,
    String? disbursementAccountId,
    String? categoryId,
    int principal = 120000,
    int rateBp = 0,
    InterestMethod method = InterestMethod.none,
    int termCount = 6,
    String startOn = '2026-12-01',
    int alreadyPaid = 0,
    String name = 'Plan',
    bool? recordDisbursement,
  }) => LoanDraft(
    name: name,
    direction: LoanDirection.payable,
    currencyCode: 'DOP',
    principalMinor: principal,
    interestRateBp: rateBp,
    interestMethod: method,
    termCount: termCount,
    frequency: LoanFrequency.monthly,
    startOn: startOn,
    paymentAccountId: cardId,
    cardAccountId: cardId,
    cardPlanKind: kind,
    disbursementAccountId: disbursementAccountId,
    purchaseCategoryId: categoryId,
    alreadyPaidCount: alreadyPaid,
    recordDisbursement: recordDisbursement ?? kind == CardPlanKind.extraFinancing,
  );

  Future<List<TransactionRow>> liveTxs(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  Future<Loan> reload(String id) async => (await f.repo.watchLoan(id).first)!;

  test('extra financing disburses to the chosen account and pays from the card', () async {
    final card = await newCard();
    final bank = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        plan(
          cardId: card.id,
          kind: CardPlanKind.extraFinancing,
          disbursementAccountId: bank.id,
          rateBp: 2400,
          method: InterestMethod.french,
          termCount: 12,
        ),
      ),
    );

    expect(loan.isCardPlan, isTrue);
    expect(loan.cardAccountId, card.id);
    expect(loan.cardPlanKind, CardPlanKind.extraFinancing);
    expect(loan.disbursementAccountId, bank.id);
    expect(loan.paymentAccountId, card.id);
    expect(loan.hasDisbursement, isTrue);
    expect(loan.remainingPrincipalMinor, 120000);
    expect((await f.accountRow(loan.accountId)).openingBalanceMinor, 0);

    final txs = await liveTxs(loan.id);
    expect(txs, hasLength(1));
    expect(txs.single.kind, 'transfer');
    expect(txs.single.accountId, loan.accountId);
    expect(txs.single.toAccountId, bank.id);
    expect(txs.single.amountMinor, 120000);

    final first = (await f.installments(loan.id)).first;
    tick();
    ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2027-01-01'));
    final principalTx = (await liveTxs(loan.id))
        .firstWhere((t) => t.kind == 'transfer' && t.toAccountId == loan.accountId);
    expect(principalTx.accountId, card.id);
    expect(principalTx.amountMinor, first.principalMinor);
    final interestTx = (await liveTxs(loan.id)).firstWhere((t) => t.kind == 'expense');
    expect(interestTx.accountId, card.id);

    final plans = await f.repo.watchCardPlans(card.id).first;
    expect(plans.map((l) => l.id), [loan.id]);
    expect(await f.repo.watchCardPlans(bank.id).first, isEmpty);
  });

  test('installment purchase records one expense on startOn and no opening balance', () async {
    final card = await newCard();
    final category = await newCategory('Electrónica');
    final loan = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: category),
      ),
    );

    expect(loan.isCardPlan, isTrue);
    expect(loan.cardPlanKind, CardPlanKind.installmentPurchase);
    expect(loan.purchaseCategoryId, category);
    expect(loan.hasDisbursement, isFalse);
    expect((await f.accountRow(loan.accountId)).openingBalanceMinor, 0);
    expect(loan.remainingPrincipalMinor, 120000);

    final txs = await liveTxs(loan.id);
    expect(txs, hasLength(1));
    final expense = txs.single;
    expect(expense.kind, 'expense');
    expect(expense.accountId, loan.accountId);
    expect(expense.amountMinor, 120000);
    expect(expense.baseAmountMinor, 120000);
    expect(expense.occurredOn, '2026-12-01');
    expect(expense.categoryId, category);

    // Reports: exactly one expense in the ledger, none on the card.
    final expenses = await (f.db.select(
      f.db.transactions,
    )..where((t) => t.kind.equals('expense') & t.deletedAt.isNull())).get();
    expect(expenses, hasLength(1));
    final cardTxs = await (f.db.select(
      f.db.transactions,
    )..where((t) => (t.accountId.equals(card.id) | t.toAccountId.equals(card.id)))).get();
    expect(cardTxs, isEmpty);
  });

  test('installment purchase requires a known expense category', () async {
    final card = await newCard();
    final r = await f.repo.create(plan(cardId: card.id, kind: CardPlanKind.installmentPurchase));
    expect(r, isA<Err<Loan>>());
    expect(
      ((r as Err<Loan>).failure as ValidationFailure).fieldErrors,
      contains('purchaseCategory'),
    );

    final missing = await f.repo.create(
      plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: 'nope'),
    );
    expect(
      ((missing as Err<Loan>).failure as ValidationFailure).fieldErrors,
      contains('purchaseCategory'),
    );
    expect(await f.allTransactions(), isEmpty);
  });

  test('editing amount and date of an installment purchase updates the expense, '
      'never duplicates', () async {
    final card = await newCard();
    final category = await newCategory('Electrónica');
    final other = await newCategory('Hogar');
    final created = ok(
      await f.repo.create(
        plan(
          cardId: card.id,
          kind: CardPlanKind.installmentPurchase,
          categoryId: category,
          rateBp: 1800,
          method: InterestMethod.french,
          alreadyPaid: 2,
        ),
      ),
    );
    final expenseId = (await liveTxs(created.id)).single.id;
    tick();

    final edited = ok(
      await f.repo.update(
        plan(
          cardId: card.id,
          kind: CardPlanKind.installmentPurchase,
          categoryId: other,
          principal: 150000,
          rateBp: 1800,
          method: InterestMethod.french,
          startOn: '2026-11-20',
          alreadyPaid: 2,
        ).copyWith(id: created.id),
      ),
    );

    final txs = await liveTxs(created.id);
    expect(txs, hasLength(1));
    final expense = txs.single;
    expect(expense.id, expenseId);
    expect(expense.amountMinor, 150000);
    expect(expense.occurredOn, '2026-11-20');
    expect(expense.categoryId, other);
    final all = await f.allTransactions();
    expect(all, hasLength(1));

    final rows = await f.installments(created.id);
    final expected = Amortization.plan(
      principalMinor: 150000,
      rateBp: 1800,
      method: InterestMethod.french,
      frequency: LoanFrequency.monthly,
      intervalDays: null,
      termCount: 6,
      firstDueOn: Amortization.firstDueOnDefault(LoanFrequency.monthly, null, '2026-11-20'),
    );
    expect(rows, hasLength(6));
    expect(rows.fold<int>(0, (s, i) => s + i.principalMinor), 150000);
    expect(
      rows.fold<int>(0, (s, i) => s + i.interestMinor),
      expected.fold<int>(0, (s, i) => s + i.interestMinor),
    );
    expect(rows.where((i) => i.status == 'paid'), hasLength(2));

    // Debt = expense − capital already paid at creation.
    final remaining = Amortization.remainingAfter(expected, 2);
    expect(edited.remainingPrincipalMinor, remaining);
    expect((await f.accountRow(created.accountId)).openingBalanceMinor, 150000 - remaining);
    expect(edited.purchaseCategoryId, other);
  });

  test('renaming a plan with payments keeps its single purchase expense', () async {
    final card = await newCard();
    final category = await newCategory('Electrónica');
    final other = await newCategory('Hogar');
    final created = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: category),
      ),
    );
    final first = (await f.installments(created.id)).first;
    tick();
    ok(await f.repo.payInstallment(created.id, parts: _full(first), paidOn: '2027-01-01'));
    tick();

    ok(
      await f.repo.update(
        plan(
          cardId: card.id,
          kind: CardPlanKind.installmentPurchase,
          categoryId: other,
          name: 'Nevera',
        ).copyWith(id: created.id),
      ),
    );

    final expenses = (await liveTxs(created.id)).where((t) => t.kind == 'expense').toList();
    expect(expenses, hasLength(1));
    expect(expenses.single.categoryId, other);
    expect(expenses.single.description, 'Nevera');
    expect((await reload(created.id)).remainingPrincipalMinor, 120000 - first.principalMinor);
  });

  test('deleting a plan soft-deletes its purchase expense', () async {
    final card = await newCard();
    final category = await newCategory('Electrónica');
    final loan = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: category),
      ),
    );
    tick();
    ok(await f.repo.delete(loan.id));

    final all = await f.allTransactions();
    expect(all, hasLength(1));
    expect(all.single.deletedAt, isNotNull);
    expect(await f.repo.watchCardPlans(card.id).first, isEmpty);
  });

  test('card plan rejects a payment account other than the card', () async {
    final card = await newCard();
    final bank = await f.newAccount('DOP');
    final category = await newCategory('Electrónica');
    final r = await f.repo.create(
      plan(
        cardId: card.id,
        kind: CardPlanKind.installmentPurchase,
        categoryId: category,
      ).copyWith(paymentAccountId: bank.id),
    );
    expect(((r as Err<Loan>).failure as ValidationFailure).fieldErrors, contains('paymentAccount'));
  });

  test('card plans get no installment notices and no overdue alert', () async {
    final card = await newCard();
    final bank = await f.newAccount('DOP');
    final category = await newCategory('Electrónica');
    final purchase = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: category),
      ),
    );
    final extra = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.extraFinancing, disbursementAccountId: bank.id),
      ),
    );
    final normal = ok(await f.repo.create(f.draft(paymentAccountId: bank.id)));

    final open = await f.repo.watchOpenInstallments().first;
    expect(open.map((e) => e.$1.id).toSet(), {purchase.id, extra.id, normal.id});

    final notices = LoanNoticeBuilder.build(
      open: open,
      cards: const [],
      now: DateTime(2026, 12, 10, 9),
      texts: _Texts(),
    );
    expect(notices.loans, isNotEmpty);
    expect(notices.loans.every((n) => n.body.startsWith('Préstamo|')), isTrue);

    // Months later every first installment is overdue; only the normal loan alerts.
    final alerts = LoanDueAlerts.select(open, DateTime(2027, 3, 1));
    expect(alerts, isNotEmpty);
    expect(alerts.every((a) => a.loan.id == normal.id), isTrue);
  });

  test(
    'back-dated extra financing already received: no disbursement, paid rows never posted',
    () async {
      final card = await newCard();
      final bank = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          plan(
            cardId: card.id,
            kind: CardPlanKind.extraFinancing,
            startOn: '2026-06-01',
            termCount: 12,
            alreadyPaid: 6,
            recordDisbursement: false,
          ),
        ),
      );

      expect(loan.hasDisbursement, isFalse);
      expect(loan.remainingPrincipalMinor, 60000);
      expect(await liveTxs(loan.id), isEmpty);
      // Rows 1..6 (Jul..Dec 1) are already paid: nothing is due up to today.
      expect(await f.repo.postDueCardPlanInstallments(today: '2026-12-10'), 0);
      expect(await liveTxs(loan.id), isEmpty);
      expect(await f.allTransactions(), isEmpty);
      expect((await f.accountRow(bank.id)).openingBalanceMinor, 0);

      // A row due after creation is still charged to the card.
      expect(await f.repo.postDueCardPlanInstallments(today: '2027-01-01'), 1);
      final txs = await liveTxs(loan.id);
      expect(txs, hasLength(1));
      expect(txs.single.accountId, card.id);
    },
  );

  test('normal loan with disbursementAccountId disburses there', () async {
    final pay = await f.newAccount('DOP');
    final other = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f
            .draft(paymentAccountId: pay.id, disbursement: true)
            .copyWith(disbursementAccountId: other.id),
      ),
    );

    expect(loan.isCardPlan, isFalse);
    expect(loan.disbursementAccountId, other.id);
    final txs = await liveTxs(loan.id);
    expect(txs, hasLength(1));
    expect(txs.single.toAccountId, other.id);

    // Unchanged edit: nothing moves.
    tick();
    ok(
      await f.repo.update(
        f
            .draft(paymentAccountId: pay.id, disbursement: true)
            .copyWith(id: loan.id, disbursementAccountId: other.id),
      ),
    );
    final after = await liveTxs(loan.id);
    expect(after, hasLength(1));
    expect(after.single.id, txs.single.id);
    expect(after.single.toAccountId, other.id);

    // Clearing it sends the disbursement back to the payment account.
    tick();
    ok(
      await f.repo.update(
        f.draft(paymentAccountId: pay.id, disbursement: true).copyWith(id: loan.id),
      ),
    );
    final back = await liveTxs(loan.id);
    expect(back, hasLength(1));
    expect(back.single.toAccountId, pay.id);
  });

  test('a plan of an archived card can still be renamed', () async {
    final card = await newCard();
    final category = await newCategory('Electrónica');
    final draft = plan(
      cardId: card.id,
      kind: CardPlanKind.installmentPurchase,
      categoryId: category,
    );
    final loan = ok(await f.repo.create(draft));
    ok(await f.accounts.setArchived(card.id, archived: true));
    tick();

    final renamed = ok(await f.repo.update(draft.copyWith(id: loan.id, name: 'Nevera')));
    expect(renamed.name, 'Nevera');
    final again = await f.repo.create(draft.copyWith(name: 'Otra'));
    expect(((again as Err<Loan>).failure as ValidationFailure).fieldErrors, contains('card'));
  });

  test('card charges category is created once', () async {
    expect(await CardChargesCategory.find(f.db), isNull);
    final ids = IdGenerator();
    final id = await CardChargesCategory.findOrCreate(f.db, ids, 1);
    expect(await CardChargesCategory.findOrCreate(f.db, ids, 2), id);
    final row = await (f.db.select(f.db.categories)..where((c) => c.id.equals(id))).getSingle();
    expect(row.name, 'Intereses y cargos de tarjeta');
    expect(row.kind, 'expense');
  });

  test('a card plan refuses an insurance', () async {
    final card = await newCard();
    final category = await newCategory('Hogar');
    final loan = ok(
      await f.repo.create(
        plan(cardId: card.id, kind: CardPlanKind.installmentPurchase, categoryId: category),
      ),
    );
    tick();
    final result = await f.repo.addInsurance(
      loan.id,
      const LoanInsuranceDraft(
        kind: InsuranceKind.life,
        amountMinor: 500,
        effectiveOn: '2026-12-01',
      ),
    );
    expect(result, isA<Err<void>>());
    final failure = (result as Err<void>).failure;
    expect(failure, isA<ValidationFailure>());
    expect((failure as ValidationFailure).fieldErrors.keys, contains('insurances'));
    expect(await f.repo.watchInsurances(loan.id).first, isEmpty);
  });
}
