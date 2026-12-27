import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/purchases/data/drift_online_purchase_repository.dart';
import 'package:finan_app/features/purchases/domain/customs_estimate.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart';
import '../../loans/presentation/loan_ui_harness.dart';

const _rate = 6000000000; // 60.00 DOP per USD

const _input = CustomsInput(
  priceUsdMinor: 10000,
  shippingUsdMinor: 0,
  weightTenthsLb: 10,
  courierPerLbMinor: 350,
  courierFixedMinor: 0,
  courierCurrency: 'USD',
  dutyBp: kDefaultDutyBp,
  itbisBp: kDefaultItbisBp,
  thresholdUsdMinor: kDefaultCustomsThresholdUsdMinor,
  baseCurrency: 'DOP',
  fxRateE8: _rate,
);

void _go(WidgetTester tester, String location) {
  final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
  container.read(routerProvider).go(location);
}

Future<void> _openDetail(WidgetTester tester, String id) async {
  _go(tester, Routes.purchases);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('purchase-$id')));
  await tester.pumpAndSettle();
}

Future<String> _seedPurchase(LoanUiHarness h, {String name = 'Audífonos'}) async {
  final repo = DriftOnlinePurchaseRepository(h.f.db, h.f.clock, IdGenerator(), h.f.txs);
  return ok(
    await h.query(
      () => repo.createFromEstimate(
        name: name,
        input: _input,
        estimate: estimateCustoms(_input),
        orderedOn: '2026-12-01',
      ),
    ),
  );
}

void main() {
  testWidgets('calculator shows no taxes at 200.00 and taxes at 200.01', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.mount();
    _go(tester, Routes.newPurchase);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Tasa USD → DOP'), '60');
    await tester.enterText(find.widgetWithText(TextField, 'Precio (USD)'), '200.00');
    await tester.pumpAndSettle();
    expect(find.text('No paga impuestos'), findsOneWidget);
    expect(find.text('Paga impuestos'), findsNothing);
    expect(find.textContaining('Es una estimación; aduanas y el courier deciden'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Precio (USD)'), '200.01');
    await tester.pumpAndSettle();
    expect(find.text('Paga impuestos'), findsOneWidget);
    expect(find.text('No paga impuestos'), findsNothing);
    await h.dispose();
  });

  testWidgets('save as purchase lists it as ordered', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.mount();
    _go(tester, Routes.newPurchase);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Tasa USD → DOP'), '60');
    await tester.enterText(find.widgetWithText(TextField, 'Precio (USD)'), '100');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar como compra'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre de la compra'), 'Zapatos');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();

    expect(find.text('Zapatos'), findsOneWidget);
    expect(find.text('Pedida'), findsOneWidget);
    expect(find.textContaining('6,000.00'), findsWidgets);
    await h.dispose();
  });

  testWidgets('a manual courier amount replaces the per-pound courier', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.mount();
    _go(tester, Routes.newPurchase);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Tasa USD → DOP'), '60');
    await tester.enterText(find.widgetWithText(TextField, 'Precio (USD)'), '100');
    await tester.pumpAndSettle();
    expect(find.textContaining('6,000.00'), findsWidgets);
    // No courier chosen: the manual amount is in the base currency.
    await tester.enterText(find.byKey(const ValueKey('calc-courier-override')), '500');
    await tester.pumpAndSettle();
    expect(find.textContaining('6,500.00'), findsWidgets);

    await tester.tap(find.text('Guardar como compra'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre de la compra'), 'Zapatos');
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();

    final rows = await h.query(() => h.f.db.select(h.f.db.onlinePurchases).get());
    expect(rows.single.estCourierMinor, 50000);
    expect(rows.single.estTotalMinor, 650000);
    await h.dispose();
  });

  testWidgets('receive with a linked expense shows estimate vs real', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final account = await h.f.newAccount('DOP');
    ok(
      await h.query(
        () => h.f.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: account.id,
            amountMinor: 550000,
            occurredAt: DateTime(2026, 12, 5),
            description: 'Audífonos Amazon',
          ),
        ),
      ),
    );
    final id = await _seedPurchase(h);
    await h.mount();
    await _openDetail(tester, id);

    expect(find.text('Estimado'), findsOneWidget);
    expect(find.textContaining('6,210.00'), findsWidgets);
    await tester.tap(find.text('Recibí el paquete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receive-product-mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enlazar gasto existente').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receive-product-expense')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audífonos Amazon').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar recepción'));
    await tester.pumpAndSettle();

    expect(find.text('Real'), findsOneWidget);
    expect(find.text('Estimado'), findsOneWidget);
    expect(find.textContaining('5,500.00'), findsWidgets);
    expect(find.textContaining('710.00'), findsWidgets); // difference
    expect(find.text('Recibí el paquete'), findsNothing);
    await h.dispose();
  });

  testWidgets('an expense without description is offered by its category and date', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final account = await h.f.newAccount('DOP');
    final categories = await h.query(() => h.f.db.select(h.f.db.categories).get());
    ok(
      await h.query(
        () => h.f.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: account.id,
            amountMinor: 550000,
            occurredAt: DateTime(2026, 12, 5),
            categoryId: categories.firstWhere((c) => c.name == 'Supermercado').id,
          ),
        ),
      ),
    );
    final id = await _seedPurchase(h);
    await h.mount();
    await _openDetail(tester, id);
    await tester.tap(find.text('Recibí el paquete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receive-product-mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enlazar gasto existente').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receive-product-expense')));
    await tester.pumpAndSettle();
    expect(find.text('Supermercado · 5 dic 2026'), findsWidgets);
    await h.dispose();
  });

  testWidgets('privacy mode hides all amounts', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final id = await _seedPurchase(h);
    await h.mount();
    await _openDetail(tester, id);
    expect(find.textContaining('6,210.00'), findsWidgets);

    final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
    container.read(privacyModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    expect(find.textContaining('6,210.00'), findsNothing);
    expect(find.textContaining('6,000.00'), findsNothing);

    _go(tester, Routes.purchases);
    await tester.pumpAndSettle();
    expect(find.text('Audífonos'), findsOneWidget);
    expect(find.textContaining('6,210.00'), findsNothing);
    await h.dispose();
  });
}
