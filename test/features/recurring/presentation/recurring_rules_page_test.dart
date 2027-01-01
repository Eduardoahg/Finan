import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/recurring/domain/notice_access.dart';
import 'package:finan_app/features/recurring/presentation/recurring_rule_form_page.dart';
import 'package:finan_app/features/recurring/providers.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/recurring_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Runs a DB call while pumping the fake clock until it completes
  /// (Drift timers live in the test zone; `runAsync` would hang).
  Future<T> query<T>(WidgetTester tester, Future<T> Function() body) async {
    T? value;
    var done = false;
    body().then((v) {
      value = v;
      done = true;
    }).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue);
    return value as T;
  }

  Future<_Fx> pumpApp(
    WidgetTester tester,
    Size size, {
    NoticeAccess access = NoticeAccess.punctual,
  }) async {
    final f = _Fx(DateTime(2026, 12, 10, 8));
    f.account = await query(tester, () => f.newAccount('DOP'));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
          noticeAccessProvider.overrideWith((ref) => access),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return f;
  }

  Future<void> dispose(WidgetTester tester, _Fx f) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, f.close);
  }

  Future<void> openRules(WidgetTester tester) async {
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otras opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recurrencias'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder nav(String label) =>
      find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;

  testWidgets('crear regla mensual aparece en la lista con "cada mes, día 5"', (tester) async {
    final f = await pumpApp(tester, const Size(500, 1800));
    await openRules(tester);
    expect(find.text('Automatiza lo que se repite'), findsOneWidget);

    await tester.tap(find.text('Recurrencia'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Netflix');
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '15.99');
    await tester.enterText(find.widgetWithText(TextField, 'Día del mes'), '5');
    await tapVisible(tester, find.text('Guardar'));

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('cada mes, día 5'), findsOneWidget);
    expect(find.text('Próximo: 5 ene 2027'), findsOneWidget);
    expect(find.text('Automática'), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('fecha pasada + autoPost muestra el aviso de N movimientos', (tester) async {
    final f = await pumpApp(tester, const Size(500, 1800));
    await openRules(tester);
    await tester.tap(find.text('Recurrencia'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Gimnasio');
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '10');

    await tapVisible(tester, find.text('Mensual'));
    await tester.tap(find.text('Semanal').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('10 dic 2026'));
    await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.text('1')));
    await tester.tap(find.text('ACEPTAR'));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('Guardar'));
    expect(find.text('Se registrarán 2 movimientos atrasados'), findsOneWidget);

    // Cancel keeps the form open and saves nothing.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva recurrencia'), findsOneWidget);
    expect(await query(tester, () => f.db.select(f.db.recurringRules).get()), isEmpty);

    await tapVisible(tester, find.text('Guardar'));
    await tester.tap(find.text('Registrar y guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Gimnasio'), findsOneWidget);
    expect(find.text('cada semana'), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('"Hacer recurrente" prellena desde la transaccion', (tester) async {
    final f = await pumpApp(tester, const Size(1280, 800));
    final account = f.account;
    await query(
      tester,
      () async => ok(
        await f.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: account.id,
            amountMinor: 125000,
            occurredAt: DateTime(2026, 12, 3, 9),
            description: 'Internet',
          ),
        ),
      ),
    );
    await tester.tap(nav('Movimientos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Internet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hacer recurrente'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'Nombre'), 'Internet');
    expect(textOf(tester, 'Monto'), '1250.00');
    // The table stays behind the form and has the date too.
    expect(
      find.descendant(of: find.byType(RecurringRuleFormPage), matching: find.text('3 dic 2026')),
      findsOneWidget,
    );

    await tapVisible(tester, find.text('Guardar'));
    expect(find.text('Internet'), findsWidgets);
    final txs = await query(tester, f.allTransactions);
    expect(txs, hasLength(1));
    expect(txs.single.recurringRuleId, isNotNull);

    // Already recurring: the selected row loses the action.
    expect(find.text('Hacer recurrente'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('la hora del aviso es opcional: se guarda, se ve y se quita', (tester) async {
    final f = await pumpApp(tester, const Size(500, 2000));
    await openRules(tester);
    await tester.tap(find.text('Recurrencia'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Netflix');
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '15.99');
    expect(find.textContaining('Sin hora, el aviso sale a las 9:00'), findsOneWidget);

    await tapVisible(tester, find.text('Hora del aviso (opcional)'));
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(inputs.first, '14');
    await tester.enterText(inputs.last, '05');
    await tester.tap(find.text('ACEPTAR'));
    await tester.pumpAndSettle();
    expect(find.text('14:05'), findsOneWidget);
    await tapVisible(tester, find.text('Guardar'));

    expect(find.text('Próximo: 10 dic 2026 · aviso 14:05'), findsOneWidget);
    var rows = await query(tester, () => f.db.select(f.db.recurringRules).get());
    expect(rows.single.noticeMinute, 14 * 60 + 5);

    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Quitar la hora'));
    expect(find.text('14:05'), findsNothing);
    await tapVisible(tester, find.text('Guardar cambios'));
    expect(find.text('Próximo: 10 dic 2026'), findsOneWidget);
    rows = await query(tester, () => f.db.select(f.db.recurringRules).get());
    expect(rows.single.noticeMinute, isNull);
    await dispose(tester, f);
  });

  for (final access in NoticeAccess.values) {
    testWidgets('avisos ${access.name}: solo dice lo que hay que arreglar', (tester) async {
      final f = await pumpApp(tester, const Size(320, 1800), access: access);
      await query(tester, () async => ok(await f.repo.save(f.draft(f.account.id))));
      await openRules(tester);
      Matcher shownIf(NoticeAccess a) => access == a ? findsOneWidget : findsNothing;
      expect(find.text('Los avisos están desactivados'), shownIf(NoticeAccess.blocked));
      expect(find.text('Abrir ajustes'), shownIf(NoticeAccess.blocked));
      expect(find.text('Los avisos pueden llegar tarde'), shownIf(NoticeAccess.late));
      expect(find.text('Permitir'), shownIf(NoticeAccess.late));

      await tester.tap(find.text('Netflix'));
      await tester.pumpAndSettle();
      expect(find.textContaining('hasta una hora tarde'), shownIf(NoticeAccess.late));
      await dispose(tester, f);
    });
  }

  testWidgets('"Ahora no" quita la tarjeta y no vuelve', (tester) async {
    final f = await pumpApp(tester, const Size(500, 1800), access: NoticeAccess.late);
    await query(tester, () async => ok(await f.repo.save(f.draft(f.account.id))));
    await openRules(tester);
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(find.text('Los avisos pueden llegar tarde'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recurrencias'));
    await tester.pumpAndSettle();
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Los avisos pueden llegar tarde'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('pausar cambia el estado mostrado', (tester) async {
    final f = await pumpApp(tester, const Size(500, 1800));
    final account = f.account;
    await query(tester, () async => ok(await f.repo.save(f.draft(account.id))));
    await openRules(tester);
    expect(find.text('Pausada'), findsNothing);

    await tester.tap(find.byTooltip('Opciones de Netflix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();
    expect(find.text('Pausada'), findsOneWidget);

    await tester.tap(find.byTooltip('Opciones de Netflix'));
    await tester.pumpAndSettle();
    expect(find.text('Pausar'), findsNothing);
    await tester.tap(find.text('Reanudar'));
    await tester.pumpAndSettle();
    expect(find.text('Pausada'), findsNothing);

    await tester.tap(find.byTooltip('Opciones de Netflix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('movimientos que ya se registraron'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('Netflix'), findsNothing);
    await dispose(tester, f);
  });
}

class _Fx extends RecurringFixture {
  _Fx(super.now);
  late Account account;
}
