import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/presentation/loan_detail_page.dart';
import 'package:finan_app/features/loans/presentation/loans_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'loan_ui_harness.dart';

void main() {
  testWidgets('las pestañas filtran por dirección', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(h.f.draft(name: 'Moto'));
    await h.create(
      h.f.draft(
        name: 'Amigo',
        direction: LoanDirection.receivable,
        rateBp: 0,
        method: InterestMethod.none,
      ),
    );
    await h.mount();
    await h.openLoans();

    expect(find.byType(LoansPage), findsOneWidget);
    expect(find.text('Moto'), findsOneWidget);
    expect(find.text('Amigo'), findsNothing);
    await tester.tap(find.text('Me deben'));
    await tester.pumpAndSettle();
    expect(find.text('Amigo'), findsOneWidget);
    expect(find.text('Moto'), findsNothing);
    await h.dispose();
  });

  testWidgets('el tile muestra pendiente, progreso con texto y próxima cuota', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    // 5 of 8 installments already paid: 75 000 of 120 000 = 62 %.
    await h.create(
      h.f.draft(
        name: 'Moto',
        principal: 12000000,
        rateBp: 0,
        method: InterestMethod.none,
        termCount: 8,
        startOn: '2026-01-01',
        alreadyPaid: 5,
      ),
    );
    await h.mount();
    await h.openLoans();

    expect(find.text('62 % pagado'), findsOneWidget);
    expect(find.textContaining('45,000.00'), findsOneWidget);
    expect(find.textContaining('Próxima cuota'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('el detalle muestra el calendario con estado en texto e icono', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(
      h.f.draft(
        name: 'Moto',
        rateBp: 0,
        method: InterestMethod.none,
        termCount: 4,
        startOn: '2026-10-01',
        alreadyPaid: 1,
      ),
    );
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();

    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.text('Pagada'), findsOneWidget);
    expect(find.text('Vencida'), findsWidgets);
    expect(find.text('Pendiente'), findsWidgets);
    expect(find.byIcon(Icons.check_circle_outline), findsWidgets);
    expect(find.text('Registrar pago'), findsOneWidget);
    expect(find.text('Abono extra'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('préstamo sin plazo muestra Registrar abono', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(
      h.f.draft(name: 'Amigo', rateBp: 0, method: InterestMethod.none, termCount: null),
    );
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Amigo'));
    await tester.pumpAndSettle();
    expect(find.text('Registrar abono'), findsOneWidget);
    expect(find.text('Registrar pago'), findsNothing);
    await h.dispose();
  });

  testWidgets('>= 1024 dp muestra lista y detalle lado a lado', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start(size: const Size(1300, 900));
    await h.create(h.f.draft(name: 'Moto'));
    await h.mount();
    await h.openLoans();

    expect(find.byType(LoanDetailPage), findsNothing);
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    expect(find.byType(LoansPage), findsOneWidget);
    expect(find.byType(LoanDetailPage), findsOneWidget);
    // Name in the tile and in the detail header.
    expect(find.text('Moto'), findsNWidgets(2));
    await h.dispose();
  });

  testWidgets('borrar pide confirmación', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await h.create(h.f.draft(name: 'Moto'));
    await h.mount();
    await h.openLoans();
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Eliminar préstamo'));
    await tester.pumpAndSettle();
    expect(find.text('Eliminar préstamo'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoanDetailPage), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar préstamo'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoanDetailPage), findsNothing);
    expect(find.text('Moto'), findsNothing);
    await h.dispose();
  });
}
