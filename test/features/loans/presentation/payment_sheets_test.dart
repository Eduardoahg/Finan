import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/money/money_formatter.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/extra_payment_savings.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/presentation/loan_payment_history.dart';
import 'package:finan_app/features/loans/presentation/loan_sheet_frame.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/loan_fixture.dart';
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

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(LoanSheetFrame), matching: find.text(text));

/// Interest saving shown in the extra-payment option [mode].
int _saving(WidgetTester tester, String mode) => tester
    .widget<AmountText>(
      find.descendant(
        of: find.byKey(ValueKey('loan-extra-$mode')),
        matching: find.byType(AmountText),
      ),
    )
    .minor;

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

void main() {
  /// Creates the loan, mounts the app and opens its detail.
  Future<(LoanUiHarness, Loan, Account)> open(
    WidgetTester tester, {
    String accountCurrency = 'DOP',
    String loanCurrency = 'DOP',
    int principal = 120000,
    LoanDirection direction = LoanDirection.payable,
    InterestMethod method = InterestMethod.french,
    int? termCount = 12,
    Future<void> Function(LoanUiHarness h, Loan loan)? before,
  }) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final account = await h.query(() => h.f.newAccount(accountCurrency));
    final loan = await h.create(
      h.f.draft(
        name: 'Moto',
        paymentAccountId: account.id,
        currency: loanCurrency,
        principal: principal,
        direction: direction,
        method: method,
        rateBp: method == InterestMethod.none ? 0 : 1200,
        termCount: termCount,
      ),
    );
    await before?.call(h, loan);
    await h.mount();
    await h.openLoans();
    if (direction == LoanDirection.receivable) {
      await tester.tap(find.text('Me deben'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    return (h, loan, account);
  }

  Future<LoanInstallmentRow> first(LoanUiHarness h, Loan loan) async =>
      (await h.query(() => h.f.installments(loan.id))).first;

  Future<List<LoanPaymentRow>> payments(LoanUiHarness h, Loan loan) => h.query(
    () => (h.f.db.select(
      h.f.db.loanPayments,
    )..where((p) => p.loanId.equals(loan.id) & p.deletedAt.isNull())).get(),
  );

  testWidgets('Registrar pago propone el total de la cuota con reparto editable', (tester) async {
    final (h, loan, _) = await open(tester);
    final inst = await first(h, loan);
    await _tap(tester, find.text('Registrar pago'));

    expect(
      _text(tester, 'loan-pay-amount'),
      _fmt.toEditableText(inst.principalMinor + inst.interestMinor, _dop),
    );
    expect(_text(tester, 'loan-pay-interest'), _fmt.toEditableText(inst.interestMinor, _dop));
    expect(_text(tester, 'loan-pay-principal'), _fmt.toEditableText(inst.principalMinor, _dop));
    expect(_inSheet(LocalDates.short(DateTime(2026, 12, 10))), findsOneWidget);

    // Moving interest into principal: principal above what is left of it.
    await _enter(tester, 'loan-pay-interest', '0');
    await _enter(
      tester,
      'loan-pay-principal',
      _fmt.toEditableText(inst.principalMinor + inst.interestMinor, _dop),
    );
    await _tap(tester, find.text('Guardar pago'));
    expect(find.text('Supera lo que falta de esta parte'), findsOneWidget);
    expect(await payments(h, loan), isEmpty);

    await _enter(tester, 'loan-pay-interest', _fmt.toEditableText(inst.interestMinor, _dop));
    await _enter(tester, 'loan-pay-principal', _fmt.toEditableText(inst.principalMinor, _dop));
    await _tap(tester, find.text('Guardar pago'));
    expect(find.text('Pago registrado'), findsOneWidget);
    expect((await first(h, loan)).status, 'paid');
    await h.dispose();
  });

  testWidgets('un monto menor muestra que la cuota quedará parcial', (tester) async {
    final (h, loan, _) = await open(tester);
    final inst = await first(h, loan);
    await _tap(tester, find.text('Registrar pago'));
    await _enter(tester, 'loan-pay-amount', '50');

    expect(find.textContaining('quedará parcial'), findsOneWidget);
    expect(_text(tester, 'loan-pay-interest'), _fmt.toEditableText(inst.interestMinor, _dop));
    expect(
      _text(tester, 'loan-pay-principal'),
      _fmt.toEditableText(5000 - inst.interestMinor, _dop),
    );
    await _tap(tester, find.text('Guardar pago'));
    final row = await first(h, loan);
    expect(row.status, 'partial');
    expect(row.paidMinor, 5000);
    await h.dispose();
  });

  testWidgets('un monto mayor ofrece el excedente como abono a capital en la misma hoja', (
    tester,
  ) async {
    final (h, loan, _) = await open(tester);
    final inst = await first(h, loan);
    final total = inst.principalMinor + inst.interestMinor;
    await _tap(tester, find.text('Registrar pago'));
    await _enter(tester, 'loan-pay-amount', _fmt.toEditableText(total + 5000, _dop));

    expect(find.text('Abono a capital'), findsOneWidget);
    expect(_text(tester, 'loan-pay-principal'), _fmt.toEditableText(inst.principalMinor, _dop));
    // One save records the installment and the extra payment.
    await _tap(tester, find.text('Guardar pago'));
    expect((await first(h, loan)).status, 'paid');
    expect(find.text('Abono extra a capital'), findsNothing);
    final rows = await payments(h, loan);
    expect([for (final p in rows) p.kind]..sort(), ['extra', 'installment']);
    expect(rows.firstWhere((p) => p.kind == 'extra').principalMinor, 5000);
    await h.dispose();
  });

  testWidgets('entre monedas pide el monto en la cuenta y la tasa de la cuenta', (tester) async {
    final (h, loan, _) = await open(
      tester,
      accountCurrency: 'EUR',
      loanCurrency: 'USD',
      before: (h, _) => h.query(() => h.f.addRate('2026-12-01', 6500000000, from: 'EUR')),
    );
    await _tap(tester, find.text('Registrar pago'));

    expect(find.text('Monto en Cuenta EUR'), findsOneWidget);
    expect(find.text('Tasa EUR → DOP'), findsOneWidget);
    expect(_text(tester, 'loan-pay-rate'), '65');

    await _tap(tester, find.text('Guardar pago'));
    expect(find.text('Indica cuánto salió o entró en la cuenta'), findsOneWidget);
    expect(await payments(h, loan), isEmpty);

    await _enter(tester, 'loan-pay-account-amount', '90');
    await _tap(tester, find.text('Guardar pago'));
    expect(await payments(h, loan), hasLength(1));
    await h.dispose();
  });

  group('pago combinado entre monedas', () {
    /// USD loan without interest (installments of 100.00) paid from an EUR
    /// account. Returns the account-side sum and the loan-side payment sum.
    Future<(int, List<LoanPaymentRow>)> payCombined(
      WidgetTester tester, {
      required String amount,
      required String accountAmount,
    }) async {
      final (h, loan, account) = await open(
        tester,
        accountCurrency: 'EUR',
        loanCurrency: 'USD',
        method: InterestMethod.none,
        before: (h, _) => h.query(() => h.f.addRate('2026-12-01', 6500000000, from: 'EUR')),
      );
      await _tap(tester, find.text('Registrar pago'));
      await _enter(tester, 'loan-pay-amount', amount);
      await _enter(tester, 'loan-pay-account-amount', accountAmount);
      await _tap(tester, find.text('Guardar pago'));
      expect(find.text('Pago registrado'), findsOneWidget);
      final txs = await h.query(
        () => (h.f.db.select(
          h.f.db.transactions,
        )..where((t) => t.loanId.equals(loan.id) & t.deletedAt.isNull())).get(),
      );
      // Movements on the payment account only (its own currency).
      final debited = txs
          .where((t) => t.accountId == account.id)
          .fold(0, (a, t) => a + t.amountMinor);
      final rows = await payments(h, loan);
      await h.dispose();
      return (debited, rows);
    }

    testWidgets('con excedente que cabe: el monto de la cuenta se debita completo', (tester) async {
      // 100.00 installment + 500.00 extra = 600.00 USD for 540.00 EUR.
      final (debited, rows) = await payCombined(tester, amount: '600', accountAmount: '540');

      expect([for (final p in rows) p.kind]..sort(), ['extra', 'installment']);
      expect(rows.firstWhere((p) => p.kind == 'extra').principalMinor, 50000);
      expect(debited, 54000);
    });

    testWidgets('con excedente limitado: se debita solo lo que el préstamo recibe', (tester) async {
      // 3 100.00 typed, but only 100.00 + 1 100.00 of principal can be
      // recorded: the 2 790.00 EUR scale to 1 080.00 EUR.
      final (debited, rows) = await payCombined(tester, amount: '3100', accountAmount: '2790');

      final extra = rows.firstWhere((p) => p.kind == 'extra');
      expect(extra.principalMinor, 110000);
      expect(rows.fold(0, (a, p) => a + p.principalMinor + p.interestMinor), 120000);
      expect(debited, 108000);
    });
  });

  testWidgets('préstamo en la moneda base: la tasa sale del monto en la cuenta (R24)', (
    tester,
  ) async {
    final (h, loan, _) = await open(tester, accountCurrency: 'USD');
    await _tap(tester, find.text('Registrar pago'));

    expect(find.text('Monto en Cuenta USD'), findsOneWidget);
    expect(find.text('Tasa USD → DOP'), findsNothing);
    await _enter(tester, 'loan-pay-account-amount', '2');
    await _tap(tester, find.text('Guardar pago'));
    expect(await payments(h, loan), hasLength(1));
    await h.dispose();
  });

  testWidgets('cancelar la hoja con excedente no guarda nada', (tester) async {
    final (h, loan, _) = await open(tester);
    final inst = await first(h, loan);
    final total = inst.principalMinor + inst.interestMinor;
    await _tap(tester, find.text('Registrar pago'));
    await _enter(tester, 'loan-pay-amount', _fmt.toEditableText(total + 5000, _dop));
    await _tap(tester, find.text('Cancelar'));

    expect(await payments(h, loan), isEmpty);
    expect((await first(h, loan)).status, 'due');
    await h.dispose();
  });

  testWidgets('el excedente se limita al capital pendiente', (tester) async {
    // No interest: 12 installments of 100.00, 1 200.00 owed.
    final (h, loan, _) = await open(tester, method: InterestMethod.none);
    await _tap(tester, find.text('Registrar pago'));
    await _enter(tester, 'loan-pay-amount', '3100');

    // After this installment only 1 100.00 of principal is left.
    expect(find.textContaining('supera el capital pendiente'), findsOneWidget);
    await _tap(tester, find.text('Guardar pago'));
    final rows = await payments(h, loan);
    expect(rows.firstWhere((p) => p.kind == 'extra').principalMinor, 110000);
    expect((await h.query(() => h.f.repo.watchLoan(loan.id).first))!.status, LoanStatus.paid);
    await h.dispose();
  });

  testWidgets('tras un pago solo a capital, propone el interés que sigue pendiente (R25)', (
    tester,
  ) async {
    late LoanInstallmentRow inst;
    final (h, _, _) = await open(
      tester,
      before: (h, loan) async {
        inst = (await h.query(() => h.f.installments(loan.id))).first;
        ok(
          await h.query(
            () => h.f.repo.payInstallment(
              loan.id,
              parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000),
              paidOn: '2026-12-10',
            ),
          ),
        );
      },
    );
    await _tap(tester, find.text('Registrar pago'));
    expect(_text(tester, 'loan-pay-interest'), _fmt.toEditableText(inst.interestMinor, _dop));
    expect(
      _text(tester, 'loan-pay-principal'),
      _fmt.toEditableText(inst.principalMinor - 5000, _dop),
    );
    await _tap(tester, find.text('Guardar pago'));
    expect(find.text('Pago registrado'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('la fecha propuesta no es anterior al último pago', (tester) async {
    final (h, _, _) = await open(
      tester,
      before: (h, loan) async {
        final inst = (await h.query(() => h.f.installments(loan.id))).first;
        ok(
          await h.query(
            () => h.f.repo.payInstallment(
              loan.id,
              parts: (
                feeMinor: 0,
                insuranceMinor: 0,
                interestMinor: inst.interestMinor,
                principalMinor: 0,
              ),
              paidOn: '2026-12-20',
            ),
          ),
        );
      },
    );
    await _tap(tester, find.text('Registrar pago'));
    expect(_inSheet(LocalDates.short(DateTime(2026, 12, 20))), findsOneWidget);
    await h.dispose();
  });

  testWidgets('abono extra con Reducir plazo marcado y el ahorro de cada opción', (tester) async {
    final (h, loan, _) = await open(tester);
    await _tap(tester, find.text('Abono extra'));
    await _enter(tester, 'loan-extra-amount', '300');

    final installments = [
      for (final r in await h.query(() => h.f.installments(loan.id)))
        LoanInstallment(
          id: r.id,
          loanId: r.loanId,
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
          status: InstallmentStatus.values.byName(r.status),
        ),
    ];
    final saving = ExtraPaymentSavings.compute(
      loan: loan,
      installments: installments,
      principalMinor: 30000,
      payments: const [],
    );
    final reduce = tester.widget<ListTile>(find.byKey(const ValueKey('loan-extra-reduceTerm')));
    final lower = tester.widget<ListTile>(
      find.byKey(const ValueKey('loan-extra-lowerInstallment')),
    );
    expect(reduce.selected, isTrue);
    expect(lower.selected, isFalse);
    expect(_saving(tester, 'reduceTerm'), saving.reduceTerm);
    expect(_saving(tester, 'lowerInstallment'), saving.lowerInstallment);
    expect(saving.reduceTerm, greaterThan(0));

    await _tap(tester, find.text('Guardar abono'));
    final paid = await payments(h, loan);
    expect(paid.single.kind, 'extra');
    expect(paid.single.principalMinor, 30000);
    await h.dispose();
  });

  testWidgets('saldar el préstamo con cuotas vencidas muestra el error en el monto', (
    tester,
  ) async {
    final (h, loan, _) = await open(
      tester,
      // 2027-02-15: the 2027-01-01 and 2027-02-01 installments are overdue.
      before: (h, _) async => h.f.clock.current = DateTime(2027, 2, 15, 8),
    );
    await _tap(tester, find.text('Abono extra'));
    await _enter(tester, 'loan-extra-amount', '1200');
    await _tap(tester, find.text('Guardar abono'));

    final amount = tester.widget<TextField>(_field('loan-extra-amount'));
    expect(amount.decoration!.errorText, 'Registra primero las cuotas vencidas');
    expect(await payments(h, loan), isEmpty);
    await h.dispose();
  });

  testWidgets('el abono avisa de las cuotas vencidas antes de guardar', (tester) async {
    final (h, _, _) = await open(
      tester,
      before: (h, _) async => h.f.clock.current = DateTime(2027, 2, 15, 8),
    );
    final notice = _inSheet('Registra primero las cuotas vencidas');
    await _tap(tester, find.text('Abono extra'));
    await _enter(tester, 'loan-extra-amount', '1199');
    expect(notice, findsNothing);
    await _enter(tester, 'loan-extra-amount', '1200');
    expect(notice, findsOneWidget);

    // After trying to save, the field says it: not twice.
    await _tap(tester, find.text('Guardar abono'));
    expect(notice, findsOneWidget);
    await h.dispose();
  });

  testWidgets('el pago de cuota avisa si el excedente salda con otra cuota vencida', (
    tester,
  ) async {
    final (h, _, _) = await open(
      tester,
      before: (h, _) async => h.f.clock.current = DateTime(2027, 2, 15, 8),
    );
    final notice = _inSheet('Registra primero las cuotas vencidas');
    await _tap(tester, find.text('Registrar pago'));
    expect(notice, findsNothing);
    await _enter(tester, 'loan-pay-amount', '2000');
    expect(notice, findsOneWidget);
    await _enter(tester, 'loan-pay-amount', '200');
    expect(notice, findsNothing);
    await h.dispose();
  });

  testWidgets('en flat el abono extra no ahorra interés', (tester) async {
    final (h, _, _) = await open(tester, method: InterestMethod.flat);
    await _tap(tester, find.text('Abono extra'));
    await _enter(tester, 'loan-extra-amount', '300');
    expect(_saving(tester, 'reduceTerm'), 0);
    expect(_saving(tester, 'lowerInstallment'), 0);
    await h.dispose();
  });

  testWidgets('préstamo sin plazo: Registrar abono con capital e interés', (tester) async {
    final (h, loan, _) = await open(tester, termCount: null, method: InterestMethod.none);
    await _tap(tester, find.text('Registrar abono'));
    await _enter(tester, 'loan-repay-principal', '100');
    await _enter(tester, 'loan-repay-interest', '5');
    await _tap(tester, find.text('Guardar abono'));
    final paid = await payments(h, loan);
    expect(paid.single.principalMinor, 10000);
    expect(paid.single.interestMinor, 500);
    await h.dispose();
  });

  testWidgets('Dar por perdido no aparece en Debo', (tester) async {
    final (h, _, _) = await open(tester);
    expect(find.text('Dar por perdido'), findsNothing);
    await h.dispose();
  });

  testWidgets('Dar por perdido en Me deben pide confirmación', (tester) async {
    final (h, loan, _) = await open(
      tester,
      direction: LoanDirection.receivable,
      method: InterestMethod.none,
    );
    await _tap(tester, find.text('Dar por perdido'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await _tap(tester, find.text('Cancelar'));
    expect((await h.query(() => h.f.repo.watchLoan(loan.id).first))!.status, LoanStatus.active);

    await _tap(tester, find.text('Dar por perdido'));
    await _tap(
      tester,
      find.descendant(of: find.byType(AlertDialog), matching: find.text('Dar por perdido')),
    );
    expect((await h.query(() => h.f.repo.watchLoan(loan.id).first))!.status, LoanStatus.writtenOff);
    await h.dispose();
  });

  testWidgets('Deshacer nombra el último pago registrado, primero en el historial (R32)', (
    tester,
  ) async {
    late int backDatedTotal;
    final (h, loan, _) = await open(
      tester,
      before: (h, loan) async {
        final inst = (await h.query(() => h.f.installments(loan.id))).first;
        ok(
          await h.query(
            () => h.f.repo.payInstallment(
              loan.id,
              parts: (
                feeMinor: 0,
                insuranceMinor: 0,
                interestMinor: inst.interestMinor,
                principalMinor: 0,
              ),
              paidOn: '2026-12-20',
            ),
          ),
        );
        h.f.clock.current = h.f.clock.current.add(const Duration(minutes: 1));
        backDatedTotal = 1000;
        ok(
          await h.query(
            () => h.f.repo.payInstallment(
              loan.id,
              parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 1000),
              paidOn: '2026-12-12',
            ),
          ),
        );
      },
    );
    final history = find.byType(LoanPaymentHistory);
    await tester.ensureVisible(history);
    final rows = find.descendant(of: history, matching: find.byType(AmountText));
    expect(tester.widget<AmountText>(rows.first).minor, backDatedTotal);

    await _tap(tester, find.text('Deshacer último pago'));
    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(
        of: dialog,
        matching: find.textContaining(LocalDates.short(DateTime(2026, 12, 12))),
      ),
      findsOneWidget,
    );
    final amount = find.descendant(of: dialog, matching: find.byType(AmountText));
    expect(tester.widget<AmountText>(amount).minor, backDatedTotal);
    expect(tester.widget<AmountText>(amount).currencyCode, loan.currencyCode);

    await _tap(tester, find.text('Deshacer'));
    final left = await payments(h, loan);
    expect(left.single.paidOn, '2026-12-20');
    await h.dispose();
  });

  testWidgets('Deshacer último pago pide confirmación', (tester) async {
    final (h, loan, _) = await open(
      tester,
      before: (h, loan) async {
        final inst = (await h.query(() => h.f.installments(loan.id))).first;
        ok(
          await h.query(
            () => h.f.repo.payInstallment(
              loan.id,
              parts: (
                feeMinor: 0,
                insuranceMinor: 0,
                interestMinor: inst.interestMinor,
                principalMinor: 0,
              ),
              paidOn: '2026-12-10',
            ),
          ),
        );
      },
    );
    await _tap(tester, find.text('Deshacer último pago'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await _tap(tester, find.text('Deshacer'));
    expect(await payments(h, loan), isEmpty);
    expect(find.text('Deshacer último pago'), findsNothing);
    await h.dispose();
  });

  group('desde un ahorro bloqueado', () {
    const warning = '¿Sacar dinero de una cuenta bloqueada?';

    /// Turns the payment account into locked savings (cooperative shares).
    Future<void> lock(LoanUiHarness h, Loan loan) async {
      final id = loan.paymentAccountId!;
      await h.query(
        () => (h.f.db.update(
          h.f.db.accounts,
        )..where((a) => a.id.equals(id))).write(const AccountsCompanion(type: Value('savings'))),
      );
      final savings = DriftSavingsRepository(h.f.db, h.f.clock, IdGenerator());
      ok(
        await h.query(
          () => savings.saveProfile(
            SavingsProfileDraft(
              accountId: id,
              institution: SavingsInstitution.cooperative,
              kind: SavingsKind.contributions,
              compounding: Compounding.monthly,
              initialRateBp: 600,
              initialRateFrom: '2026-01-01',
            ),
          ),
        ),
      );
    }

    /// Saving asks first: "Cancelar" records nothing and leaves the sheet
    /// usable, "Registrar igual" records the payment.
    Future<void> expectAsks(
      WidgetTester tester,
      LoanUiHarness h,
      Loan loan, {
      required String save,
    }) async {
      await _tap(tester, find.text(save));
      expect(find.text(warning), findsOneWidget);
      await _tap(
        tester,
        find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancelar')),
      );
      expect(await payments(h, loan), isEmpty);
      await _tap(tester, find.text(save));
      await _tap(tester, find.text('Registrar igual'));
      expect(await payments(h, loan), hasLength(1));
      await h.dispose();
    }

    testWidgets('pagar la cuota avisa', (tester) async {
      final (h, loan, _) = await open(tester, before: lock);
      await _tap(tester, find.text('Registrar pago'));
      await expectAsks(tester, h, loan, save: 'Guardar pago');
    });

    testWidgets('un abono extra avisa', (tester) async {
      final (h, loan, _) = await open(tester, before: lock);
      await _tap(tester, find.text('Abono extra'));
      await _enter(tester, 'loan-extra-amount', '50');
      await expectAsks(tester, h, loan, save: 'Guardar abono');
    });

    testWidgets('un abono sin plazo avisa', (tester) async {
      final (h, loan, _) = await open(
        tester,
        before: lock,
        method: InterestMethod.none,
        termCount: null,
      );
      await _tap(tester, find.text('Registrar abono'));
      await _enter(tester, 'loan-repay-principal', '50');
      await expectAsks(tester, h, loan, save: 'Guardar abono');
    });

    testWidgets('cobrar un préstamo no avisa: el dinero entra', (tester) async {
      final (h, loan, _) = await open(
        tester,
        before: lock,
        direction: LoanDirection.receivable,
        method: InterestMethod.none,
        termCount: null,
      );
      await _tap(tester, find.text('Registrar abono'));
      await _enter(tester, 'loan-repay-principal', '50');
      await _tap(tester, find.text('Guardar abono'));
      expect(find.text(warning), findsNothing);
      expect(await payments(h, loan), hasLength(1));
      await h.dispose();
    });
  });
}
