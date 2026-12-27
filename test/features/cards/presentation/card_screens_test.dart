import 'package:drift/drift.dart' show Value;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/presentation/card_cycle_card.dart';
import 'package:finan_app/features/cards/presentation/card_plan_form_page.dart';
import 'package:finan_app/features/cards/presentation/card_plans_card.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/presentation/loan_detail_page.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart';
import '../../loans/presentation/loan_ui_harness.dart';

/// Card with its cut on the 5th and payment on the 12th: on 2026-12-10 the
/// last statement is 2026-12-05 and the payment is due in 2 days.
Future<Account> _card(LoanUiHarness h, {String currency = 'DOP'}) async => ok(
  await h.query(
    () => h.f.accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: currency,
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        statementDay: 5,
        paymentDueDay: 12,
      ),
    ),
  ),
);

Future<void> _expense(LoanUiHarness h, String accountId, DateTime on, int amount) async => ok(
  await h.query(
    () => h.f.txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: accountId,
        amountMinor: amount,
        occurredAt: on,
      ),
    ),
  ),
);

Future<String> _categoryId(LoanUiHarness h, String name) async {
  final rows = await h.query(() => h.f.db.select(h.f.db.categories).get());
  return rows.firstWhere((c) => c.name == name).id;
}

LoanDraft _purchase(String cardId, String categoryId, {String startOn = '2026-10-01'}) => LoanDraft(
  name: 'Nevera',
  direction: LoanDirection.payable,
  currencyCode: 'DOP',
  principalMinor: 600000,
  interestRateBp: 0,
  interestMethod: InterestMethod.none,
  termCount: 6,
  frequency: LoanFrequency.monthly,
  startOn: startOn,
  paymentAccountId: cardId,
  cardAccountId: cardId,
  cardPlanKind: CardPlanKind.installmentPurchase,
  purchaseCategoryId: categoryId,
);

void _go(WidgetTester tester, String location) {
  final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
  container.read(routerProvider).go(location);
}

Finder _inside(Type widget, Finder matching) =>
    find.descendant(of: find.byType(widget), matching: matching);

void main() {
  testWidgets('card detail shows spent since statement and amount due', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    await _expense(h, card.id, DateTime(2026, 11, 20), 500000);
    await _expense(h, card.id, DateTime(2026, 12, 8), 120000);
    await h.mount();
    _go(tester, Routes.account(card.id));
    await tester.pumpAndSettle();

    expect(find.byType(CardCycleCard), findsOneWidget);
    expect(_inside(CardCycleCard, find.text('Este ciclo')), findsOneWidget);
    expect(_inside(CardCycleCard, find.text('A pagar')), findsOneWidget);
    expect(_inside(CardCycleCard, find.textContaining('1,200.00')), findsOneWidget);
    expect(_inside(CardCycleCard, find.textContaining('5,000.00')), findsOneWidget);
    // Amber notice: due in 2 days, with icon and text.
    expect(_inside(CardCycleCard, find.text('Vence en 2 días')), findsOneWidget);
    expect(_inside(CardCycleCard, find.byIcon(Icons.schedule)), findsOneWidget);
    expect(_inside(CardCycleCard, find.text('Pagar tarjeta')), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
    container.read(privacyModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    expect(_inside(CardCycleCard, find.textContaining('5,000.00')), findsNothing);
    expect(_inside(CardCycleCard, find.textContaining('1,200.00')), findsNothing);
    await h.dispose();
  });

  testWidgets('min payment saves and shows', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    await _expense(h, card.id, DateTime(2026, 11, 20), 500000);
    await h.mount();
    _go(tester, Routes.account(card.id));
    await tester.pumpAndSettle();

    expect(_inside(CardCycleCard, find.text('Sin anotar')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card-min-payment')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('card-min-payment-field')), '350');
    await tester.tap(find.byKey(const ValueKey('card-min-payment-save')));
    await tester.pumpAndSettle();

    expect(_inside(CardCycleCard, find.text('Sin anotar')), findsNothing);
    expect(_inside(CardCycleCard, find.textContaining('350.00')), findsOneWidget);
    await h.dispose();
  });

  testWidgets("new installment purchase plan appears in the card's list and not in Loans", (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    await h.mount();
    _go(tester, Routes.account(card.id));
    await tester.pumpAndSettle();

    await tester.tap(_inside(CardPlansCard, find.text('Nuevo plan')));
    await tester.pumpAndSettle();
    expect(find.byType(CardPlanFormPage), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Nevera');
    await tester.enterText(find.byKey(const ValueKey('card-plan-principal')), '6000');
    await tester.enterText(find.byKey(const ValueKey('card-plan-term')), '6');
    await tester.tap(find.byKey(const ValueKey('card-plan-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supermercado').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();

    expect(find.byType(CardPlanFormPage), findsNothing);
    expect(_inside(CardPlansCard, find.text('Nevera')), findsOneWidget);
    expect(_inside(CardPlansCard, find.text('0 de 6 cuotas pagadas')), findsOneWidget);
    expect(_inside(CardPlansCard, find.textContaining('6,000.00')), findsOneWidget);

    await h.openLoans();
    expect(find.text('Nevera'), findsNothing);
    await h.dispose();
  });

  testWidgets('extra financing form requires a destination account', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    await h.mount();
    _go(tester, Routes.newCardPlan(card.id));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Extrafinanciamiento'));
    await tester.pumpAndSettle();
    // Starting today it records the disbursement: no installments already paid.
    expect(find.byKey(const ValueKey('card-plan-already-paid')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Efectivo');
    await tester.enterText(find.byKey(const ValueKey('card-plan-principal')), '10000');
    await tester.enterText(find.byKey(const ValueKey('card-plan-term')), '12');
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();

    expect(find.byType(CardPlanFormPage), findsOneWidget);
    expect(find.text('Elige la cuenta que recibe el dinero'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('extra financing already received records no disbursement', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    await h.mount();
    _go(tester, Routes.newCardPlan(card.id));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Extrafinanciamiento'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('card-plan-destination')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card-plan-received')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('card-plan-destination')), findsNothing);
    expect(find.byKey(const ValueKey('card-plan-already-paid')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Efectivo');
    await tester.enterText(find.byKey(const ValueKey('card-plan-principal')), '10000');
    await tester.enterText(find.byKey(const ValueKey('card-plan-term')), '12');
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();

    expect(find.byType(CardPlanFormPage), findsNothing);
    final loans = await h.query(() => h.f.db.select(h.f.db.loans).get());
    expect(loans.single.cardPlanKind, CardPlanKind.extraFinancing.name);
    expect(loans.single.disbursementAccountId, isNull);
    final txs = await h.query(() => h.f.db.select(h.f.db.transactions).get());
    expect(txs, isEmpty);
    await h.dispose();
  });

  testWidgets('a plan with charged installments locks amount, dates and terms', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category));
    await h.query(() => h.f.repo.postDueCardPlanInstallments(today: '2026-12-10'));
    await h.mount();

    // The generic loan edit route never edits a card plan.
    _go(tester, Routes.editLoan(plan.id));
    await tester.pumpAndSettle();
    expect(find.byType(CardPlanFormPage), findsOneWidget);

    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
        matchRoot: true,
      ),
    );
    expect(field('card-plan-name').enabled ?? true, isTrue);
    expect(field('card-plan-principal').enabled, isFalse);
    expect(field('card-plan-term').enabled, isFalse);
    expect(field('card-plan-rate').enabled, isFalse);
    expect(find.textContaining('ya tiene cuotas cobradas'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Nevera nueva');
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();
    expect(find.byType(CardPlanFormPage), findsNothing);
    final saved = (await h.query(() => h.f.repo.watchLoan(plan.id).first))!;
    expect(saved.name, 'Nevera nueva');
    await h.dispose();
  });

  testWidgets('a foreign-currency card without a stored rate says how to add it', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h, currency: 'USD');
    await h.mount();
    _go(tester, Routes.newCardPlan(card.id));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Laptop');
    await tester.enterText(find.byKey(const ValueKey('card-plan-principal')), '600');
    await tester.enterText(find.byKey(const ValueKey('card-plan-term')), '6');
    await tester.tap(find.byKey(const ValueKey('card-plan-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supermercado').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();

    expect(find.byType(CardPlanFormPage), findsOneWidget);
    expect(find.textContaining('Falta la tasa de cambio USD → DOP'), findsOneWidget);
    expect(find.text('Agregar tasa'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('an undone auto-posted installment asks to pay it by hand', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category));
    await h.query(() => h.f.repo.postDueCardPlanInstallments(today: '2026-12-10'));
    ok(await h.query(() => h.f.repo.deleteLastPayment(plan.id)));
    await h.mount();
    _go(tester, Routes.account(card.id));
    await tester.pumpAndSettle();

    expect(_inside(CardPlansCard, find.text('1 de 6 cuotas pagadas')), findsOneWidget);
    expect(_inside(CardPlansCard, find.textContaining('págala a mano')), findsOneWidget);

    await tester.tap(_inside(CardPlansCard, find.text('Nevera')));
    await tester.pumpAndSettle();
    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.text('Págala a mano'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a card plan detail offers no insurance', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category, startOn: '2026-12-01'));
    await h.mount();
    _go(tester, Routes.cardPlan(card.id, plan.id));
    await tester.pumpAndSettle();

    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.text('Agregar seguro'), findsNothing);
    await h.dispose();
  });

  testWidgets('the plan route only opens plans of that card', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final other = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category, startOn: '2026-12-01'));
    await h.mount();
    _go(tester, Routes.cardPlan(other.id, plan.id));
    await tester.pumpAndSettle();

    expect(find.text('No se encontró el préstamo'), findsOneWidget);
    expect(find.text('Nevera'), findsNothing);
    await h.dispose();
  });

  testWidgets('renaming a plan without payments keeps its terms', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category, startOn: '2026-12-01'));
    final before = await h.query(() => h.f.installments(plan.id));
    await h.mount();
    _go(tester, Routes.editCardPlan(card.id, plan.id));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Nevera grande');
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();
    expect(find.byType(CardPlanFormPage), findsNothing);

    final saved = (await h.query(() => h.f.repo.watchLoan(plan.id).first))!;
    expect(saved.name, 'Nevera grande');
    expect(saved.principalMinor, plan.principalMinor);
    expect(saved.termCount, plan.termCount);
    expect(saved.startOn, plan.startOn);
    expect(saved.firstDueOn, plan.firstDueOn);
    final after = await h.query(() => h.f.installments(plan.id));
    expect([for (final i in after) i.id], [for (final i in before) i.id]);
    await h.dispose();
  });

  testWidgets('a plan whose category was archived still opens and keeps it', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    final category = await _categoryId(h, 'Supermercado');
    final plan = await h.create(_purchase(card.id, category, startOn: '2026-12-01'));
    await h.query(
      () => (h.f.db.update(h.f.db.categories)..where((c) => c.id.equals(category))).write(
        const CategoriesCompanion(isArchived: Value(true)),
      ),
    );
    await h.mount();
    _go(tester, Routes.editCardPlan(card.id, plan.id));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_inside(CardPlanFormPage, find.textContaining('Supermercado')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('card-plan-name')), 'Nevera grande');
    await tester.tap(find.byKey(const ValueKey('card-plan-save')));
    await tester.pumpAndSettle();
    final saved = (await h.query(() => h.f.repo.watchLoan(plan.id).first))!;
    expect(saved.name, 'Nevera grande');
    expect(saved.purchaseCategoryId, category);
    await h.dispose();
  });

  testWidgets('an archived card offers no new plan', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final card = await _card(h);
    ok(await h.query(() => h.f.accounts.setArchived(card.id, archived: true)));
    await h.mount();
    _go(tester, Routes.account(card.id));
    await tester.pumpAndSettle();

    expect(find.byType(CardPlansCard), findsOneWidget);
    expect(_inside(CardPlansCard, find.text('Nuevo plan')), findsNothing);
    await h.dispose();
  });
}
