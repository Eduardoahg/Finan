import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/purchases/data/customs_category.dart';
import 'package:finan_app/features/purchases/data/drift_online_purchase_repository.dart';
import 'package:finan_app/features/purchases/domain/customs_estimate.dart';
import 'package:finan_app/features/purchases/domain/online_purchase.dart';
import 'package:finan_app/features/purchases/domain/online_purchase_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

const _rate = 6000000000; // 60.00 DOP per USD

const _input = CustomsInput(
  priceUsdMinor: 30000,
  shippingUsdMinor: 2000,
  weightTenthsLb: 35,
  courierPerLbMinor: 350,
  courierFixedMinor: 0,
  courierCurrency: 'USD',
  dutyBp: kDefaultDutyBp,
  itbisBp: kDefaultItbisBp,
  thresholdUsdMinor: kDefaultCustomsThresholdUsdMinor,
  baseCurrency: 'DOP',
  fxRateE8: _rate,
);

Future<String> _category(LoanFixture f) async {
  await f.db
      .into(f.db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: 'cat-tech',
          createdAt: 1,
          updatedAt: 1,
          kind: 'expense',
          name: 'Electrónica',
        ),
      );
  return 'cat-tech';
}

void main() {
  late LoanFixture f;
  late DriftOnlinePurchaseRepository repo;
  final estimate = estimateCustoms(_input);

  setUp(() {
    f = LoanFixture(DateTime(2026, 12, 12, 9));
    repo = DriftOnlinePurchaseRepository(f.db, f.clock, IdGenerator(), f.txs);
  });
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<String> create({String name = 'Audífonos', String orderedOn = '2026-12-01'}) async => ok(
    await repo.createFromEstimate(
      name: name,
      input: _input,
      estimate: estimate,
      orderedOn: orderedOn,
    ),
  );

  Future<OnlinePurchase> load(String id) async => (await repo.watch(id).first)!;

  Future<List<TransactionRow>> liveTxs() =>
      (f.db.select(f.db.transactions)..where((t) => t.deletedAt.isNull())).get();

  Future<TransactionRow> txRow(String id) =>
      (f.db.select(f.db.transactions)..where((t) => t.id.equals(id))).getSingle();

  Future<String> newExpense(String accountId, int amount) async {
    final entry = ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: accountId,
          amountMinor: amount,
          occurredAt: DateTime(2026, 12, 1, 12),
          description: 'Amazon',
        ),
      ),
    );
    return entry.id;
  }

  Future<Loan> installmentPlan({required int principal}) async {
    final card = ok(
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
    return ok(
      await f.repo.create(
        LoanDraft(
          name: 'Laptop en cuotas',
          direction: LoanDirection.payable,
          currencyCode: 'DOP',
          principalMinor: principal,
          interestRateBp: 0,
          interestMethod: InterestMethod.none,
          termCount: 6,
          frequency: LoanFrequency.monthly,
          startOn: '2026-12-01',
          paymentAccountId: card.id,
          cardAccountId: card.id,
          cardPlanKind: CardPlanKind.installmentPurchase,
          purchaseCategoryId: await _category(f),
        ),
      ),
    );
  }

  test('create from estimate stores the estimate and status ordered', () async {
    final id = await create();
    final p = await load(id);
    expect(p.name, 'Audífonos');
    expect(p.status, PurchaseStatus.ordered);
    expect(p.orderedOn, '2026-12-01');
    expect(p.baseCurrency, 'DOP');
    expect(p.priceUsdMinor, 30000);
    expect(p.shippingUsdMinor, 2000);
    expect(p.weightTenthsLb, 35);
    expect(p.dutyBp, 2000);
    expect(p.itbisBp, 1800);
    expect(p.thresholdUsdMinor, 20000);
    expect(p.fxRateE8, _rate);
    expect(p.estProductMinor, estimate.productMinor);
    expect(p.estCourierMinor, estimate.courierMinor);
    expect(p.estTaxesMinor, estimate.taxesMinor);
    expect(p.estTotalMinor, estimate.totalMinor);
    expect(p.parts, isEmpty);
    expect(p.realTotalMinor, 0);
    expect(await repo.watchAll().first, [p]);
  });

  test('receive with new expenses creates three expenses linked by role', () async {
    final bank = await f.newAccount('DOP');
    final id = await create();
    tick();
    ok(
      await repo.receive(
        id,
        d: ReceiveDraft(
          product: NewExpense(accountId: bank.id, amountMinor: 1920000, occurredOn: '2026-12-01'),
          courier: NewExpense(accountId: bank.id, amountMinor: 84000, occurredOn: '2026-12-10'),
          taxes: NewExpense(accountId: bank.id, amountMinor: 834000, occurredOn: '2026-12-10'),
        ),
      ),
    );

    final p = await load(id);
    expect(p.status, PurchaseStatus.received);
    expect(p.parts.map((x) => x.role).toSet(), PurchaseRole.values.toSet());
    final txs = await liveTxs();
    expect(txs, hasLength(3));
    expect(txs.every((t) => t.kind == 'expense' && t.onlinePurchaseId == id), isTrue);
    final customs = await CustomsCategory.find(f.db);
    expect(customs, isNotNull);
    TransactionRow byRole(String role) => txs.singleWhere((t) => t.purchaseRole == role);
    expect(byRole('courier').categoryId, customs);
    expect(byRole('taxes').categoryId, customs);
    expect(byRole('product').categoryId, isNull);
    expect(byRole('product').amountMinor, 1920000);
    expect(byRole('courier').occurredOn, '2026-12-10');

    // Reports see three ordinary expenses.
    final totals = await f.txs
        .watchTotals(from: DateTime(2026, 12), to: DateTime(2026, 12, 31))
        .first;
    expect(totals.expenseBaseMinor, 1920000 + 84000 + 834000);
  });

  test('linking an existing expense does not create another', () async {
    final bank = await f.newAccount('DOP');
    final existing = await newExpense(bank.id, 1900000);
    final id = await create();
    final before = (await liveTxs()).length;
    tick();
    ok(await repo.receive(id, d: ReceiveDraft(product: LinkExpense(existing))));

    expect((await liveTxs()).length, before);
    final row = await txRow(existing);
    expect(row.onlinePurchaseId, id);
    expect(row.purchaseRole, 'product');
    expect(row.amountMinor, 1900000);
    expect(row.categoryId, isNull);
    final p = await load(id);
    expect(p.realProductMinor, 1900000);
    expect(p.status, PurchaseStatus.received);

    // A linked expense stays editable in amount and keeps its link.
    tick();
    ok(
      await f.txs.save(
        TransactionDraft.fromEntry((await f.txs.getById(existing))!).copyWith(amountMinor: 1950000),
      ),
    );
    expect((await txRow(existing)).onlinePurchaseId, id);
    expect((await load(id)).realProductMinor, 1950000);

    // Deleting it clears the link.
    tick();
    ok(await f.txs.delete(existing));
    final deleted = await txRow(existing);
    expect(deleted.onlinePurchaseId, isNull);
    expect(deleted.purchaseRole, isNull);
    expect((await load(id)).parts, isEmpty);
  });

  test('cannot link a loan expense or an expense already linked', () async {
    final plan = await installmentPlan(principal: 1800000);
    final planExpense = (await liveTxs()).singleWhere((t) => t.loanId == plan.id);
    final id = await create();
    final r1 = await repo.receive(id, d: ReceiveDraft(product: LinkExpense(planExpense.id)));
    expect(r1, isA<Err<void>>());
    expect((await txRow(planExpense.id)).onlinePurchaseId, isNull);
    expect((await load(id)).status, PurchaseStatus.ordered);

    final bank = await f.newAccount('DOP');
    final expense = await newExpense(bank.id, 500000);
    final other = await create(name: 'Teclado');
    ok(await repo.receive(other, d: ReceiveDraft(product: LinkExpense(expense))));
    final r2 = await repo.receive(id, d: ReceiveDraft(product: LinkExpense(expense)));
    expect(r2, isA<Err<void>>());
    expect((await txRow(expense)).onlinePurchaseId, other);

    // An income cannot be linked either.
    final income = ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 100,
          occurredAt: DateTime(2026, 12, 1, 12),
        ),
      ),
    );
    expect(
      await repo.receive(id, d: ReceiveDraft(product: LinkExpense(income.id))),
      isA<Err<void>>(),
    );
  });

  test('linking a card plan uses its principal as the real product amount', () async {
    final plan = await installmentPlan(principal: 1800000);
    final before = (await liveTxs()).length;
    final id = await create();
    tick();
    ok(await repo.receive(id, d: ReceiveDraft(product: LinkCardPlan(plan.id))));

    expect((await liveTxs()).length, before);
    final p = await load(id);
    expect(p.productLoanId, plan.id);
    expect(p.parts, isEmpty);
    expect(p.realProductMinor, 1800000);
    expect(p.realTotalMinor, 1800000);
    final planExpense = (await liveTxs()).singleWhere((t) => t.loanId == plan.id);
    expect(planExpense.onlinePurchaseId, isNull);

    // Only installment purchases can be linked.
    final other = await create(name: 'Otro');
    final bank = await f.newAccount('DOP');
    final regularLoan = ok(await f.repo.create(f.draft(paymentAccountId: bank.id)));
    expect(
      await repo.receive(other, d: ReceiveDraft(product: LinkCardPlan(regularLoan.id))),
      isA<Err<void>>(),
    );
  });

  test('a card plan linked to a live purchase cannot be linked to another', () async {
    final plan = await installmentPlan(principal: 1800000);
    final first = await create();
    tick();
    ok(await repo.receive(first, d: ReceiveDraft(product: LinkCardPlan(plan.id))));

    final second = await create(name: 'Otro');
    tick();
    final r = await repo.receive(second, d: ReceiveDraft(product: LinkCardPlan(plan.id)));
    expect(r, isA<Err<void>>());
    expect((await load(second)).status, PurchaseStatus.ordered);

    // Once the first purchase is deleted the plan is free again.
    ok(await repo.delete(first));
    tick();
    ok(await repo.receive(second, d: ReceiveDraft(product: LinkCardPlan(plan.id))));
    expect((await load(second)).productLoanId, plan.id);
  });

  test('estimate vs real totals in base currency', () async {
    final dop = await f.newAccount('DOP');
    final usd = await f.newAccount('USD');
    final id = await create();
    tick();
    ok(
      await repo.receive(
        id,
        d: ReceiveDraft(
          // 320.00 USD at 61.00 → 19,520.00 DOP.
          product: NewExpense(
            accountId: usd.id,
            amountMinor: 32000,
            occurredOn: '2026-12-01',
            fxRateE8: 6100000000,
          ),
          courier: NewExpense(accountId: dop.id, amountMinor: 90000, occurredOn: '2026-12-10'),
        ),
      ),
    );
    final p = await load(id);
    expect(p.realProductMinor, 1952000);
    expect(p.realCourierMinor, 90000);
    expect(p.realTaxesMinor, 0);
    expect(p.realTotalMinor, 1952000 + 90000);
    expect(p.estTotalMinor, estimate.totalMinor);
    expect(p.differenceMinor, p.realTotalMinor - estimate.totalMinor);
  });

  test('deleting a purchase keeps the expenses and clears the links', () async {
    final bank = await f.newAccount('DOP');
    final id = await create();
    tick();
    ok(
      await repo.receive(
        id,
        d: ReceiveDraft(
          product: NewExpense(accountId: bank.id, amountMinor: 1920000, occurredOn: '2026-12-01'),
          taxes: NewExpense(accountId: bank.id, amountMinor: 834000, occurredOn: '2026-12-10'),
        ),
      ),
    );
    tick();
    ok(await repo.delete(id));

    expect(await repo.watch(id).first, isNull);
    expect(await repo.watchAll().first, isEmpty);
    final txs = await liveTxs();
    expect(txs, hasLength(2));
    expect(txs.every((t) => t.onlinePurchaseId == null && t.purchaseRole == null), isTrue);
    final row = await (f.db.select(
      f.db.onlinePurchases,
    )..where((p) => p.id.equals(id))).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.syncState, 1);
  });

  test('watchAll lists ordered first, then by orderedOn desc; cancel', () async {
    final a = await create(name: 'A', orderedOn: '2026-11-01');
    final b = await create(name: 'B', orderedOn: '2026-12-05');
    final c = await create(name: 'C', orderedOn: '2026-12-01');
    tick();
    ok(await repo.cancel(b));
    expect((await repo.watchAll().first).map((p) => p.id), [c, a, b]);
    expect((await load(b)).status, PurchaseStatus.cancelled);
    expect(await repo.receive(b, d: const ReceiveDraft()), isA<Err<void>>());
  });
}
