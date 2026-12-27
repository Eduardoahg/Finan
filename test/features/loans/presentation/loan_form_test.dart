import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/loan_fixture.dart';
import 'loan_ui_harness.dart';

void main() {
  Finder input(String key) =>
      find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(TextField));

  String interest(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('loan-preview-interest')),
          matching: find.byType(Text),
        ),
      )
      .data!;

  Future<void> type(WidgetTester tester, String key, String text) async {
    final direct = find.byKey(ValueKey(key));
    final target = tester.any(direct) && tester.widget(direct) is TextField ? direct : input(key);
    await tester.enterText(target, text);
    await tester.pump();
  }

  Future<void> openForm(WidgetTester tester, LoanUiHarness h) async {
    await h.mount();
    await h.openLoans();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
  }

  Future<void> saveEdit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('loan-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(WidgetTester tester, LoanUiHarness h) async {
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();
  }

  testWidgets('editar el plazo de un préstamo desembolsado conserva la transferencia', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final pay = await h.query(() => h.f.newAccount('DOP'));
    await h.create(h.f.draft(name: 'Moto', paymentAccountId: pay.id, disbursement: true));
    await openEdit(tester, h);
    expect(
      tester.widget<SwitchListTile>(find.byKey(const ValueKey('loan-disbursement'))).value,
      isTrue,
    );
    await type(tester, 'loan-term', '6');
    await saveEdit(tester);
    final txs = await h.query(() => h.f.allTransactions());
    final live = txs.where((t) => t.deletedAt == null).toList();
    expect(live, hasLength(1));
    expect(live.single.amountMinor, 120000);
    final loan = (await h.query(() => h.f.repo.watchLoans().first)).single;
    expect(loan.termCount, 6);
    expect(loan.remainingPrincipalMinor, 120000);
    await h.dispose();
  });

  testWidgets('editar un préstamo desembolsado en otra moneda conserva ambos montos', (
    tester,
  ) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.query(() => h.f.addRate('2026-11-30', 6000000000));
    final pay = await h.query(() => h.f.newAccount('DOP'));
    await h.create(
      h.f.draft(
        name: 'Moto',
        paymentAccountId: pay.id,
        currency: 'USD',
        principal: 10000,
        disbursement: true,
        disbursementAmount: 600000,
      ),
    );
    await openEdit(tester, h);
    await type(tester, 'loan-term', '6');
    await saveEdit(tester);
    final live = (await h.query(() => h.f.allTransactions())).where((t) => t.deletedAt == null);
    expect(live, hasLength(1));
    expect(live.single.amountMinor, 10000);
    expect(live.single.toAmountMinor, 600000);
    await h.dispose();
  });

  testWidgets('cuotas ya pagadas oculto no bloquea el guardado', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final pay = await h.query(() => h.f.newAccount('DOP'));
    await openForm(tester, h);
    await type(tester, 'loan-name', 'Moto');
    await type(tester, 'loan-principal', '1200');
    await type(tester, 'loan-rate', '0');
    await type(tester, 'loan-term', '12');
    await type(tester, 'loan-already-paid', '3');
    // Picking an account and recording the disbursement hides the field.
    await tester.tap(find.byKey(ValueKey('loan-account-${pay.id}-null')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuenta DOP · DOP').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('loan-disbursement')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loan-already-paid')), findsNothing);
    await saveEdit(tester);
    expect((await h.query(() => h.f.repo.watchLoans().first)), hasLength(1));
    await h.dispose();
  });

  testWidgets('la moneda sigue a la cuenta de pago hasta que se elige a mano', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.query(() => h.f.newAccount('DOP'));
    final usd = await h.query(() => h.f.newAccount('USD'));
    await openForm(tester, h);
    String currency() => tester
        .widget<DropdownButtonFormField<String>>(
          find.byWidgetPredicate(
            (w) =>
                w is DropdownButtonFormField<String> && w.key.toString().contains('loan-currency'),
          ),
        )
        .initialValue!;
    expect(currency(), 'DOP');
    await tester.tap(find.byWidgetPredicate((w) => w.key.toString().contains('loan-account-')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuenta USD · USD').last);
    await tester.pumpAndSettle();
    expect(usd.currencyCode, 'USD');
    expect(currency(), 'USD');
    await h.dispose();
  });

  testWidgets('la vista previa cambia con plazo y tasa', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);

    await type(tester, 'loan-principal', '1200');
    await type(tester, 'loan-rate', '12');
    await type(tester, 'loan-term', '12');
    expect(find.text('Cuota 1 · 10 ene 2027'), findsOneWidget);
    expect(find.text('y 6 cuotas más'), findsOneWidget);
    final before = interest(tester);

    await type(tester, 'loan-term', '3');
    expect(find.textContaining('más'), findsNothing);
    expect(find.textContaining('Cuota 3 ·'), findsOneWidget);
    final afterTerm = interest(tester);
    expect(afterTerm, isNot(before));

    await type(tester, 'loan-rate', '24');
    final afterRate = interest(tester);
    expect(afterRate, isNot(afterTerm));
    await h.dispose();
  });

  testWidgets('sin plazo oculta método y plazo', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);

    expect(find.byKey(const ValueKey('loan-term')), findsOneWidget);
    expect(find.byKey(const ValueKey('loan-method')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('loan-open-ended')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loan-term')), findsNothing);
    expect(find.byKey(const ValueKey('loan-method')), findsNothing);
    await h.dispose();
  });

  testWidgets('el error de validación sale en línea en el campo', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);

    await type(tester, 'loan-principal', '1200');
    await type(tester, 'loan-term', '12');
    await tester.ensureVisible(find.byKey(const ValueKey('loan-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
    expect(find.text('El nombre debe tener entre 1 y 80 caracteres'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('crea un préstamo y vuelve a la lista', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await openForm(tester, h);

    await type(tester, 'loan-name', 'Moto');
    await type(tester, 'loan-principal', '1200');
    await type(tester, 'loan-rate', '0');
    await type(tester, 'loan-term', '12');
    await tester.ensureVisible(find.byKey(const ValueKey('loan-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
    expect(find.text('Nuevo préstamo'), findsWidgets);
    expect(find.text('Moto'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('con pagos se bloquean los campos financieros', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final loan = await h.create(h.f.draft(name: 'Moto'));
    await h.query(() => h.f.addPayment(loan.id, 'installment'));
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(input('loan-principal')).enabled, isFalse);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('loan-rate'))).enabled, isFalse);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('loan-term'))).enabled, isFalse);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('loan-name'))).enabled, isNot(false));
    expect(find.textContaining('Con pagos registrados'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('sin pagos la edición precarga y permite cambiar el plazo', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(h.f.draft(name: 'Moto', rateBp: 0, method: InterestMethod.none));
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar préstamo'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byKey(const ValueKey('loan-name'))).controller!.text,
      'Moto',
    );
    expect(tester.widget<TextField>(find.byKey(const ValueKey('loan-term'))).enabled, isNot(false));
    await type(tester, 'loan-term', '6');
    await tester.ensureVisible(find.byKey(const ValueKey('loan-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
    final saved = await h.query(() => h.f.repo.watchLoans().first);
    expect(saved.single.termCount, 6);
    final rows = await h.query(() => h.f.installments(saved.single.id));
    expect(rows.where((r) => r.deletedAt == null), hasLength(6));
    await h.dispose();
  });

  group('prestar desde un ahorro bloqueado', () {
    const warning = '¿Sacar dinero de una cuenta bloqueada?';

    /// A locked savings account (cooperative shares) as the only account.
    Future<String> locked(LoanUiHarness h) async {
      final id = (await h.query(() => h.f.newAccount('DOP'))).id;
      await h.query(
        () => (h.f.db.update(
          h.f.db.accounts,
        )..where((a) => a.id.equals(id))).write(const AccountsCompanion(type: Value('savings'))),
      );
      ok(
        await h.query(
          () => DriftSavingsRepository(h.f.db, h.f.clock, IdGenerator()).saveProfile(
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
      return id;
    }

    Future<int> movements(LoanUiHarness h) async =>
        (await h.query(() => h.f.allTransactions())).where((t) => t.deletedAt == null).length;

    Future<void> answer(WidgetTester tester, String label) async {
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(label)));
      await tester.pumpAndSettle();
    }

    Future<void> fill(WidgetTester tester, {required bool lend}) async {
      if (lend) {
        await tester.tap(find.text('Me deben').last);
        await tester.pumpAndSettle();
      }
      await type(tester, 'loan-name', 'Moto');
      await type(tester, 'loan-principal', '1200');
      await type(tester, 'loan-term', '12');
      final account = find.byWidgetPredicate((w) => w.key.toString().contains('loan-account-'));
      await tester.ensureVisible(account);
      await tester.pumpAndSettle();
      await tester.tap(account);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuenta DOP · DOP').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('loan-disbursement')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('loan-disbursement')));
      await tester.pumpAndSettle();
    }

    testWidgets('crear un "Me deben" avisa; Cancelar no guarda nada', (tester) async {
      final h = LoanUiHarness(tester);
      await h.start();
      await locked(h);
      await openForm(tester, h);
      await fill(tester, lend: true);
      await saveEdit(tester);
      expect(find.text(warning), findsOneWidget);
      await answer(tester, 'Cancelar');
      expect(await movements(h), 0);

      await saveEdit(tester);
      await answer(tester, 'Registrar igual');
      expect(await movements(h), 1);
      await h.dispose();
    });

    testWidgets('recibir un préstamo en esa cuenta no avisa', (tester) async {
      final h = LoanUiHarness(tester);
      await h.start();
      await locked(h);
      await openForm(tester, h);
      await fill(tester, lend: false);
      await saveEdit(tester);
      expect(find.text(warning), findsNothing);
      expect(await movements(h), 1);
      await h.dispose();
    });

    testWidgets('editar solo pregunta si sale más dinero', (tester) async {
      final h = LoanUiHarness(tester);
      await h.start();
      final id = await locked(h);
      await h.create(
        h.f.draft(
          name: 'Moto',
          paymentAccountId: id,
          direction: LoanDirection.receivable,
          disbursement: true,
        ),
      );
      await h.mount();
      await h.openLoans();
      await tester.tap(find.text('Me deben'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Moto'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Editar préstamo'));
      await tester.pumpAndSettle();
      await type(tester, 'loan-term', '6');
      await saveEdit(tester);
      expect(find.text(warning), findsNothing);

      await tester.tap(find.byTooltip('Editar préstamo'));
      await tester.pumpAndSettle();
      await type(tester, 'loan-principal', '1500');
      await saveEdit(tester);
      expect(find.text(warning), findsOneWidget);
      await answer(tester, 'Registrar igual');
      expect((await h.query(() => h.f.repo.watchLoans().first)).single.principalMinor, 150000);
      await h.dispose();
    });
  });
}
