import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/loan_fixture.dart';
import 'loan_ui_harness.dart';

void main() {
  Finder input(String key) =>
      find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(TextField));

  Future<void> type(WidgetTester tester, String key, String text) async {
    final direct = find.byKey(ValueKey(key));
    final target = tester.any(direct) && tester.widget(direct) is TextField ? direct : input(key);
    await tester.ensureVisible(target);
    await tester.enterText(target, text);
    await tester.pump();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String key, String label) async {
    await tapKey(tester, key);
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester, LoanUiHarness h) async {
    await h.mount();
    await h.openLoans();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
  }

  Future<void> openMore(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Más condiciones'));
    await tester.pump();
    await tester.tap(find.text('Más condiciones'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('loan-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
  }

  /// Waits out the "saved" snackbar so it does not clash with the next route.
  Future<void> dismissSnackBar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  Future<Loan> onlyLoan(LoanUiHarness h) async =>
      (await h.query(() => h.f.repo.watchLoans().first)).single;

  Future<void> fillBasics(WidgetTester tester, {String rate = '12', String term = '12'}) async {
    await type(tester, 'loan-name', 'Moto');
    await type(tester, 'loan-principal', '120000');
    await type(tester, 'loan-rate', rate);
    if (term.isNotEmpty) await type(tester, 'loan-term', term);
  }

  String amountField(WidgetTester tester, String key) {
    final direct = find.byKey(ValueKey(key));
    final target = tester.widget(direct) is TextField ? direct : input(key);
    return tester.widget<TextField>(target).controller!.text;
  }

  testWidgets('tasa por período mensual 1.5 guarda 18 % anual y se vuelve a mostrar', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    await fillBasics(tester, rate: '1.5');
    await tester.tap(find.text('Por período'));
    await tester.pumpAndSettle();
    await save(tester);
    final loan = await onlyLoan(h);
    await dismissSnackBar(tester);
    expect(loan.interestRateBp, 1800);
    expect(loan.rateEntry, RateEntry.perPeriod);

    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(const ValueKey('loan-rate'))).controller!.text,
      '1.5',
    );
    await h.dispose();
  });

  testWidgets('tasa por período no exacta con días personalizados da error de campo', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    await fillBasics(tester, rate: '0.33');
    await pick(tester, 'loan-frequency', 'Cada N días');
    await type(tester, 'loan-interval', '10');
    await tester.tap(find.text('Por período'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(find.text('Esa tasa por período no equivale a una tasa anual exacta'), findsOneWidget);
    expect(await h.query(() => h.f.repo.watchLoans().first), isEmpty);
    await h.dispose();
  });

  testWidgets('Solo rédito oculta el plazo, avisa, guarda y se puede editar', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    await fillBasics(tester, term: '');
    await pick(tester, 'loan-method', 'Solo rédito');
    expect(find.byKey(const ValueKey('loan-term')), findsNothing);
    expect(find.byKey(const ValueKey('loan-interest-only-notice')), findsOneWidget);
    await save(tester);
    final loan = await onlyLoan(h);
    expect(loan.interestMethod, InterestMethod.interestOnly);
    expect(loan.termCount, isNull);
    await dismissSnackBar(tester);

    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();
    expect(find.text('Solo rédito'), findsOneWidget);
    expect(find.byKey(const ValueKey('loan-term')), findsNothing);
    await h.dispose();
  });

  testWidgets('Más condiciones está plegada por defecto', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    expect(find.text('Más condiciones'), findsOneWidget);
    expect(find.byKey(const ValueKey('loan-closing-percent')), findsNothing);
    await openMore(tester);
    expect(find.byKey(const ValueKey('loan-closing-percent')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('gastos de cierre por porcentaje con mínimo y máximo calculan el monto', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    await type(tester, 'loan-principal', '100000');
    await openMore(tester);
    await type(tester, 'loan-closing-percent', '3.5');
    await type(tester, 'loan-closing-min', '3000');
    await type(tester, 'loan-closing-max', '6000');
    expect(amountField(tester, 'loan-closing-amount'), '3500.00');
    await type(tester, 'loan-principal', '1000000');
    expect(amountField(tester, 'loan-closing-amount'), '6000.00');
    await type(tester, 'loan-principal', '10000');
    expect(amountField(tester, 'loan-closing-amount'), '3000.00');
    await h.dispose();
  });

  testWidgets('la vista previa muestra seguro, Recibes y Pagarás en total', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.query(() => h.f.newAccount('DOP'));
    await openForm(tester, h);
    await fillBasics(tester, rate: '0', term: '12');
    await openMore(tester);
    await type(tester, 'loan-closing-amount', '1000');
    await tapKey(tester, 'loan-insurance-add');
    await type(tester, 'loan-insurance-amount-0', '500');
    expect(find.text('Seguro'), findsWidgets);
    expect(find.text('Recibes'), findsOneWidget);
    expect(find.text('Pagarás en total'), findsOneWidget);
    int minor(String key) => tester.widget<AmountText>(find.byKey(ValueKey(key))).minor;
    expect(minor('loan-preview-received'), 11900000);
    // 12 x (10000 principal + 500 insurance) + 1000 closing cost.
    expect(minor('loan-preview-total'), 12700000);
    await h.dispose();
  });

  testWidgets('garantía de ahorros deja elegir cuenta y monto y se guarda', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final acc = ok(
      await h.query(
        () => h.f.accounts.save(
          Account(
            id: '',
            name: 'Ahorro grande',
            type: AccountType.savings,
            currencyCode: 'DOP',
            openingBalanceMinor: 100000000,
            openingDate: DateTime(2026, 1),
          ),
        ),
      ),
    );
    await openForm(tester, h);
    await fillBasics(tester);
    await openMore(tester);
    expect(find.byKey(const ValueKey('loan-guarantee-account-0')), findsNothing);
    await pick(tester, 'loan-collateral-kind', 'Ahorros');
    await pick(tester, 'loan-guarantee-account-0', 'Ahorro grande · DOP');
    await type(tester, 'loan-guarantee-amount-0', '5000');
    await save(tester);
    final loan = await onlyLoan(h);
    expect(loan.collateralKind, CollateralKind.savings);
    final stored = await h.query(() => h.f.db.select(h.f.db.loanGuarantees).get());
    expect(stored.single.accountId, acc.id);
    expect(stored.single.amountMinor, 500000);
    await h.dispose();
  });

  testWidgets('Me deben oculta seguros, cierre y garantía de ahorros', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);
    await tester.tap(find.text('Me deben'));
    await tester.pumpAndSettle();
    await openMore(tester);
    expect(find.byKey(const ValueKey('loan-insurance-add')), findsNothing);
    expect(find.byKey(const ValueKey('loan-closing-percent')), findsNothing);
    expect(find.byKey(const ValueKey('loan-closing-amount')), findsNothing);
    await tapKey(tester, 'loan-collateral-kind');
    expect(find.text('Ahorros'), findsNothing);
    expect(find.text('Propiedad'), findsWidgets);
    await h.dispose();
  });

  testWidgets('al editar se cargan seguros y condiciones guardadas', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(
      h.f
          .draft(name: 'Moto')
          .copyWith(
            lateFeeKind: LateFeeKind.percent,
            lateFeeBp: 500,
            insurances: const [
              LoanInsuranceDraft(
                kind: InsuranceKind.life,
                amountMinor: 50000,
                effectiveOn: '2026-12-01',
              ),
            ],
          ),
    );
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();
    final list = find
        .ancestor(of: find.byKey(const ValueKey('loan-name')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('loan-insurance-amount-0')),
      300,
      scrollable: list,
    );
    expect(amountField(tester, 'loan-insurance-amount-0'), '500.00');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('loan-late-value')),
      300,
      scrollable: list,
    );
    expect(amountField(tester, 'loan-late-value'), '5');
    await h.dispose();
  });

  testWidgets('con gastos de cierre y sin pagos se editan los términos, no el cierre', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start(size: const Size(500, 4000));
    final account = await h.query(() => h.f.newAccount('DOP'));
    await h.create(
      h.f.draft(name: 'Moto', paymentAccountId: account.id).copyWith(closingCostMinor: 35000),
    );
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Con pagos registrados solo puedes'), findsNothing);
    bool enabled(String key) => tester.widget<TextField>(input(key).first).enabled ?? true;
    expect(enabled('loan-closing-amount'), isFalse);

    await type(tester, 'loan-term', '6');
    await save(tester);
    final saved = await onlyLoan(h);
    expect(saved.termCount, 6);
    expect(saved.closingCostMinor, 35000);
    await h.dispose();
  });
}
