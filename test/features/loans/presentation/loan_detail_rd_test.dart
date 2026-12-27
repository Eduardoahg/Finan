import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/money/money_formatter.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/core/widgets/form_fields.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/loans/presentation/loan_sheet_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/loan_fixture.dart' show ok;
import 'loan_ui_harness.dart';

const _fmt = MoneyFormatter();
final _dop = Currency.of('DOP');

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
  matchRoot: true,
);

String _text(WidgetTester tester, String key) =>
    tester.widget<TextField>(_field(key)).controller!.text;

Future<void> _enter(WidgetTester tester, String key, String value) async {
  final field = _field(key);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

int _saving(WidgetTester tester, String mode) => tester
    .widget<AmountText>(
      find.descendant(
        of: find.byKey(ValueKey('loan-extra-$mode')),
        matching: find.byType(AmountText),
      ),
    )
    .minor;

void main() {
  /// Creates the loan from [make], runs [before], mounts and opens its detail.
  Future<(LoanUiHarness, Loan)> open(
    WidgetTester tester,
    LoanDraft Function(LoanUiHarness h, String accountId) make, {
    Future<void> Function(LoanUiHarness h, Loan loan)? before,
  }) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final account = await h.query(() => h.f.newAccount('DOP'));
    final loan = await h.create(make(h, account.id));
    await before?.call(h, loan);
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    return (h, loan);
  }

  LoanDraft french(LoanUiHarness h, String accountId, {String startOn = '2026-12-01'}) =>
      h.f.draft(name: 'Moto', paymentAccountId: accountId, startOn: startOn);

  // Table reads go straight to the DB: `watch(...).first` can hang under the
  // fake clock of widget tests.
  Future<List<LoanPaymentRow>> payments(LoanUiHarness h, Loan loan) => h.query(
    () => (h.f.db.select(
      h.f.db.loanPayments,
    )..where((p) => p.loanId.equals(loan.id) & p.deletedAt.isNull())).get(),
  );

  Future<List<LoanRateChangeRow>> rateChanges(LoanUiHarness h, Loan loan) => h.query(
    () => (h.f.db.select(
      h.f.db.loanRateChanges,
    )..where((r) => r.loanId.equals(loan.id) & r.deletedAt.isNull())).get(),
  );

  group('detalle RD', () {
    testWidgets('resumen con costo real, seguro en el calendario, tasas, seguros y garantía', (
      tester,
    ) async {
      final (h, _) = await open(
        tester,
        (h, id) => french(h, id).copyWith(
          closingCostMinor: 35000,
          collateralKind: CollateralKind.vehicle,
          collateralNote: 'Toyota Corolla 2018',
          insurances: [
            const LoanInsuranceDraft(
              kind: InsuranceKind.life,
              label: 'Vida Banco',
              amountMinor: 150000,
              effectiveOn: '2026-12-01',
            ),
          ],
        ),
      );

      expect(find.text('Costo real'), findsOneWidget);
      expect(find.text('Recibes'), findsOneWidget);
      expect(find.text('Pagarás en total'), findsOneWidget);
      expect(find.text('Garantía'), findsOneWidget);
      expect(find.text('Vehículo'), findsOneWidget);
      expect(find.text('Toyota Corolla 2018'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Historial de tasas'), 300);
      expect(find.text('Tasa inicial'), findsOneWidget);
      expect(find.text('12 %'), findsWidgets);
      // Schedule column: every installment shows its insurance.
      expect(find.textContaining('Seguro:'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Vida Banco'), 300);
      expect(find.text('Seguros'), findsOneWidget);
      expect(find.text('Desde 1 dic 2026'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('solo rédito: muestra rédito pagado, capital y el aviso tras 3 pagos', (
      tester,
    ) async {
      final (h, loan) = await open(
        tester,
        (h, id) => h.f.draft(
          name: 'Moto',
          paymentAccountId: id,
          method: InterestMethod.interestOnly,
          termCount: null,
          rateBp: 2400,
          principal: 1000000,
          startOn: '2026-08-01',
        ),
        before: (h, loan) async {
          for (var n = 0; n < 3; n++) {
            final next = (await h.query(() => h.f.installments(loan.id)))
                .firstWhere((i) => i.status == 'due');
            ok(
              await h.query(
                () => h.f.repo.payInstallment(
                  loan.id,
                  parts: (
                    feeMinor: 0,
                    insuranceMinor: 0,
                    interestMinor: next.interestMinor,
                    principalMinor: 0,
                  ),
                  paidOn: '2026-12-05',
                ),
              ),
            );
          }
        },
      );

      expect(find.text('Rédito pagado'), findsOneWidget);
      expect(find.text('Capital pagado'), findsOneWidget);
      expect(find.text('Tu deuda no está bajando'), findsOneWidget);
      // The notice carries an icon, not only the amber color.
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Tu deuda no está bajando'), matching: find.byType(Card)),
          matching: find.byIcon(Icons.trending_flat),
        ),
        findsOneWidget,
      );
      expect(find.text('Registrar pago'), findsOneWidget);
      expect(find.text('Registrar abono'), findsNothing);
      expect(loan.interestMethod, InterestMethod.interestOnly);
      await h.dispose();
    });

    testWidgets('con menos de 3 pagos solo rédito no hay aviso', (tester) async {
      final (h, _) = await open(
        tester,
        (h, id) => h.f.draft(
          name: 'Moto',
          paymentAccountId: id,
          method: InterestMethod.interestOnly,
          termCount: null,
          rateBp: 2400,
          principal: 1000000,
          startOn: '2026-08-01',
        ),
      );
      expect(find.text('Rédito pagado'), findsOneWidget);
      expect(find.text('Tu deuda no está bajando'), findsNothing);
      await h.dispose();
    });
  });

  group('pagos con mora y penalidad', () {
    LoanDraft late(LoanUiHarness h, String id) => french(
      h,
      id,
      startOn: '2026-10-30',
    ).copyWith(lateFeeKind: LateFeeKind.fixed, lateFeeMinor: 5000, lateGraceDays: 0);

    testWidgets('cuota atrasada propone la mora y se cobra al confirmar', (tester) async {
      final (h, loan) = await open(tester, late);
      await _tap(tester, find.text('Registrar pago'));

      expect(find.text('Mora por 10 días de atraso'), findsOneWidget);
      expect(_text(tester, 'loan-pay-fee'), _fmt.toEditableText(5000, _dop));

      await _tap(tester, find.text('Guardar pago'));
      expect(find.text('Pago registrado'), findsOneWidget);
      final rows = await payments(h, loan);
      expect(rows.single.feeMinor, 5000);
      expect(rows.single.kind, 'installment');
      await h.dispose();
    });

    testWidgets('la mora se puede dejar en 0: no se cobra', (tester) async {
      final (h, loan) = await open(tester, late);
      await _tap(tester, find.text('Registrar pago'));
      await _enter(tester, 'loan-pay-fee', '0');
      await _tap(tester, find.text('Guardar pago'));

      expect(find.text('Pago registrado'), findsOneWidget);
      expect((await payments(h, loan)).single.feeMinor, 0);
      await h.dispose();
    });

    testWidgets('una mora editada no se vuelve a proponer al cambiar la fecha', (tester) async {
      final (h, loan) = await open(tester, late);
      await _tap(tester, find.text('Registrar pago'));
      await _enter(tester, 'loan-pay-fee', '0');
      final date = find.descendant(
        of: find.byType(LoanSheetFrame),
        matching: find.byType(DateField),
      );
      tester.widget<DateField>(date).onChanged(DateTime(2026, 12, 12));
      await tester.pumpAndSettle();
      expect(_text(tester, 'loan-pay-fee'), '0');
      await _tap(tester, find.text('Guardar pago'));

      expect(find.text('Pago registrado'), findsOneWidget);
      final row = (await payments(h, loan)).single;
      expect(row.feeMinor, 0);
      expect(row.feeTxId, isNull);
      await h.dispose();
    });

    testWidgets('dentro de los días de gracia no hay línea de mora', (tester) async {
      final (h, _) = await open(tester, (h, id) => late(h, id).copyWith(lateGraceDays: 15));
      await _tap(tester, find.text('Registrar pago'));
      expect(find.textContaining('Mora por'), findsNothing);
      expect(find.byKey(const ValueKey('loan-pay-fee')), findsNothing);
      await h.dispose();
    });

    testWidgets('la cuota con seguro se paga con el reparto completo', (tester) async {
      final (h, loan) = await open(
        tester,
        (h, id) => french(h, id).copyWith(
          insurances: [
            const LoanInsuranceDraft(
              kind: InsuranceKind.life,
              amountMinor: 150000,
              effectiveOn: '2026-12-01',
            ),
          ],
        ),
      );
      await _tap(tester, find.text('Registrar pago'));
      expect(_text(tester, 'loan-pay-insurance'), _fmt.toEditableText(150000, _dop));
      await _tap(tester, find.text('Guardar pago'));

      expect(find.text('Pago registrado'), findsOneWidget);
      expect((await payments(h, loan)).single.insuranceMinor, 150000);
      await h.dispose();
    });

    testWidgets('pagar más que el rédito ofrece abono a capital con penalidad propuesta', (
      tester,
    ) async {
      final (h, loan) = await open(
        tester,
        (h, id) => h.f
            .draft(
              name: 'Moto',
              paymentAccountId: id,
              method: InterestMethod.interestOnly,
              termCount: null,
              rateBp: 2400,
              principal: 1000000,
              startOn: '2026-12-01',
            )
            .copyWith(prepayPenaltyBp: 200),
      );
      final first = (await h.query(() => h.f.installments(loan.id))).first;
      await _tap(tester, find.text('Registrar pago'));
      await _enter(
        tester,
        'loan-pay-amount',
        _fmt.toEditableText(first.interestMinor + 100000, _dop),
      );
      // The excess is offered in the same sheet with the 2 % penalty proposed.
      expect(find.text('Abono a capital'), findsOneWidget);
      expect(_text(tester, 'loan-pay-extra-penalty'), _fmt.toEditableText(2000, _dop));
      await _tap(tester, find.text('Guardar pago'));

      final rows = await payments(h, loan);
      expect([for (final p in rows) p.kind]..sort(), ['extra', 'installment']);
      final extra = rows.firstWhere((p) => p.kind == 'extra');
      expect(extra.principalMinor, 100000);
      expect(extra.feeMinor, 2000);
      // The penalty is an expense on the payment account.
      final expenses = await h.query(
        () => (h.f.db.select(
          h.f.db.transactions,
        )..where((t) => t.kind.equals('expense') & t.loanId.equals(loan.id))).get(),
      );
      expect(expenses.map((t) => t.amountMinor), contains(2000));
      await h.dispose();
    });

    testWidgets('abono extra muestra la penalidad y el ahorro neto de ella', (tester) async {
      final (h, loan) = await open(tester, (h, id) => french(h, id).copyWith(prepayPenaltyBp: 200));
      await _tap(tester, find.text('Abono extra'));
      await _enter(tester, 'loan-extra-amount', _fmt.toEditableText(50000, _dop));

      expect(_text(tester, 'loan-extra-penalty'), _fmt.toEditableText(1000, _dop));
      expect(find.text('Ahorro neto de interés:'), findsNWidgets(2));
      final net = _saving(tester, 'reduceTerm');
      // Same payment without the penalty: the figure grows by exactly it.
      await _enter(tester, 'loan-extra-penalty', '0');
      expect(find.text('Ahorro de interés:'), findsNWidgets(2));
      expect(_saving(tester, 'reduceTerm') - net, 1000);

      await _enter(tester, 'loan-extra-penalty', _fmt.toEditableText(1000, _dop));
      await _tap(
        tester,
        find.descendant(of: find.byType(LoanSheetFrame), matching: find.text('Guardar abono')),
      );
      expect(find.text('Abono registrado'), findsOneWidget);
      final extra = (await payments(h, loan)).firstWhere((p) => p.kind == 'extra');
      expect(extra.feeMinor, 1000);
      expect(extra.principalMinor, 50000);
      await h.dispose();
    });

    testWidgets('abono extra de solo rédito no ofrece replanificar', (tester) async {
      final (h, loan) = await open(
        tester,
        (h, id) => h.f.draft(
          name: 'Moto',
          paymentAccountId: id,
          method: InterestMethod.interestOnly,
          termCount: null,
          rateBp: 2400,
          principal: 1000000,
        ),
      );
      await _tap(tester, find.text('Abono extra'));
      expect(find.text('Reducir plazo'), findsNothing);
      expect(find.text('Bajar cuota'), findsNothing);
      await _enter(tester, 'loan-extra-amount', _fmt.toEditableText(50000, _dop));
      expect(find.text('Ahorro de interés:'), findsOneWidget);
      await _tap(
        tester,
        find.descendant(of: find.byType(LoanSheetFrame), matching: find.text('Guardar abono')),
      );
      expect((await payments(h, loan)).single.principalMinor, 50000);
      await h.dispose();
    });

    testWidgets('con solo gastos de cierre no hay pago que deshacer', (tester) async {
      final (h, loan) = await open(
        tester,
        (h, id) => french(h, id).copyWith(closingCostMinor: 35000),
      );
      expect((await payments(h, loan)).single.kind, 'closingCost');
      expect(find.text('Deshacer último pago'), findsNothing);
      await h.dispose();
    });
  });

  group('seguros', () {
    const life = LoanInsuranceDraft(
      kind: InsuranceKind.life,
      label: 'Vida',
      amountMinor: 150000,
      effectiveOn: '2026-12-01',
    );

    Future<List<LoanInsuranceRow>> insurances(LoanUiHarness h, Loan loan) => h.query(
      () =>
          (h.f.db.select(h.f.db.loanInsurances)
                ..where((i) => i.loanId.equals(loan.id) & i.deletedAt.isNull())
                ..orderBy([(i) => OrderingTerm.asc(i.effectiveOn)]))
              .get(),
    );

    Future<List<LoanInstallmentRow>> rows(LoanUiHarness h, Loan loan) =>
        h.query(() => h.f.installments(loan.id));

    testWidgets('agregar un seguro lo cobra en las cuotas pendientes', (tester) async {
      final (h, loan) = await open(tester, french);
      await _tap(tester, find.byKey(const ValueKey('loan-insurance-add')));
      await _enter(tester, 'loan-insurance-sheet-amount', '500');
      await _tap(tester, find.text('Guardar seguro'));

      final stored = (await insurances(h, loan)).single;
      expect(stored.amountMinor, 50000);
      expect(stored.effectiveOn, '2026-12-10');
      expect((await rows(h, loan)).every((r) => r.insuranceMinor == 50000), isTrue);
      await h.dispose();
    });

    testWidgets('cambiar el monto desde una fecha reprecia las cuotas abiertas desde ella', (
      tester,
    ) async {
      final (h, loan) = await open(tester, (h, id) => french(h, id).copyWith(insurances: [life]));
      final id = (await insurances(h, loan)).single.id;
      await _tap(tester, find.byKey(ValueKey('loan-insurance-change-$id')));
      await _enter(tester, 'loan-insurance-sheet-amount', '2000');
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2027, 3, 15));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Guardar cambio'));

      final stored = await insurances(h, loan);
      expect(stored, hasLength(2));
      expect(stored.first.amountMinor, 150000);
      expect(stored.first.endsOn, '2027-03-15');
      expect(stored.last.amountMinor, 200000);
      expect(stored.last.effectiveOn, '2027-03-15');
      for (final r in await rows(h, loan)) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2027-03-15') >= 0 ? 200000 : 150000);
      }
      await h.dispose();
    });

    testWidgets('terminar un seguro deja de cobrarlo desde esa fecha', (tester) async {
      final (h, loan) = await open(tester, (h, id) => french(h, id).copyWith(insurances: [life]));
      final id = (await insurances(h, loan)).single.id;
      await _tap(tester, find.byKey(ValueKey('loan-insurance-end-$id')));
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2027, 6, 1));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Terminar seguro'));

      expect((await insurances(h, loan)).single.endsOn, '2027-06-01');
      for (final r in await rows(h, loan)) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2027-06-01') >= 0 ? 0 : 150000);
      }
      expect(find.byKey(ValueKey('loan-insurance-change-$id')), findsNothing);
      await h.dispose();
    });

    testWidgets('una fecha que no es posterior al inicio del seguro se muestra en la hoja', (
      tester,
    ) async {
      final (h, loan) = await open(tester, (h, id) => french(h, id).copyWith(insurances: [life]));
      final id = (await insurances(h, loan)).single.id;
      await _tap(tester, find.byKey(ValueKey('loan-insurance-change-$id')));
      await _enter(tester, 'loan-insurance-sheet-amount', '2000');
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2026, 12, 1));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Guardar cambio'));

      expect(find.textContaining('posterior al inicio del seguro'), findsOneWidget);
      expect(await insurances(h, loan), hasLength(1));
      await h.dispose();
    });
  });

  group('cambiar tasa', () {
    testWidgets('tasa anual con fecha: recalcula las cuotas y se puede deshacer', (tester) async {
      final (h, loan) = await open(tester, french);
      final before = await h.query(() => h.f.installments(loan.id));

      await _tap(tester, find.text('Cambiar tasa'));
      await _enter(tester, 'loan-rate-change', '18');
      await _tap(tester, find.text('Guardar tasa'));

      expect(find.text('Tasa cambiada'), findsOneWidget);
      final changes = await rateChanges(h, loan);
      expect(changes.single.rateBp, 1800);
      expect(changes.single.effectiveOn, '2026-12-10');
      final after = await h.query(() => h.f.installments(loan.id));
      expect(after.first.interestMinor, greaterThan(before.first.interestMinor));
      expect(find.text('Desde 10 dic 2026'), findsWidgets);

      await _tap(tester, find.text('Deshacer último cambio de tasa'));
      expect(find.text('Cambio de tasa deshecho'), findsOneWidget);
      expect(await rateChanges(h, loan), isEmpty);
      final restored = await h.query(() => h.f.installments(loan.id));
      expect(restored.map((i) => i.interestMinor), before.map((i) => i.interestMinor));
      expect(find.text('Deshacer último cambio de tasa'), findsNothing);
      await h.dispose();
    });

    testWidgets('tasa por período y otra fecha se guardan como anual', (tester) async {
      final (h, loan) = await open(tester, french);

      await _tap(tester, find.text('Cambiar tasa'));
      await _tap(tester, find.text('Por período'));
      await _enter(tester, 'loan-rate-change', '1.5');
      // The date picker is a dialog: the field's callback sets the date.
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2027, 3, 15));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Guardar tasa'));

      final change = (await rateChanges(h, loan)).single;
      expect(change.rateBp, 1800, reason: '1.5 % monthly is 18 % annual');
      expect(change.effectiveOn, '2027-03-15');
      await h.dispose();
    });

    testWidgets('una tasa no válida o una fecha anterior al inicio se rechazan', (tester) async {
      final (h, loan) = await open(tester, french);

      await _tap(tester, find.text('Cambiar tasa'));
      await _enter(tester, 'loan-rate-change', 'abc');
      await _tap(tester, find.text('Guardar tasa'));
      expect(find.text('Tasa no válida'), findsOneWidget);

      await _enter(tester, 'loan-rate-change', '18');
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2026, 12, 1));
      await tester.pumpAndSettle();
      // The loan's start day itself is a valid change date.
      await _tap(tester, find.text('Guardar tasa'));
      expect(await rateChanges(h, loan), hasLength(1));
      // A second change on a day that already has one is refused inline.
      await _tap(tester, find.text('Cambiar tasa'));
      await _enter(tester, 'loan-rate-change', '20');
      tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2026, 12, 1));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Guardar tasa'));
      expect(
        find.text('La fecha debe ser posterior al inicio del préstamo y al último cambio de tasa'),
        findsOneWidget,
      );
      expect(await rateChanges(h, loan), hasLength(1));
      await h.dispose();
    });
  });
}
