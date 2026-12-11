import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    await tester.tap(find.byKey(const ValueKey('loan-save')));
    await tester.pumpAndSettle();
    expect(find.text('Cuota 6 ·'), findsNothing);
    await h.dispose();
  });
}
