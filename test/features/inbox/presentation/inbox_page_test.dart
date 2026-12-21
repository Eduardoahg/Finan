import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Clock extends Clock {
  @override
  DateTime now() => DateTime(2026, 12, 20, 9);

  @override
  int nowUtcMs() => now().toUtc().millisecondsSinceEpoch;
}

String _fixture(String name) => File('test/features/inbox/fixtures/$name').readAsStringSync();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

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

  Future<AppDatabase> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _Clock();
    await query(
      tester,
      () => DriftAccountRepository(db, clock, IdGenerator()).save(
        Account(
          id: '',
          name: 'Visa',
          type: AccountType.creditCard,
          currencyCode: 'DOP',
          openingBalanceMinor: 0,
          openingDate: DateTime(2026, 1),
          last4: '1111',
        ),
      ),
    );
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> dispose(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, db.close);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openInbox(WidgetTester tester) async {
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Pendientes de revisión'));
  }

  Future<void> pasteText(WidgetTester tester, String text) async {
    await tapVisible(tester, find.text('Pegar alerta'));
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).maxLength, 10000);
    await tester.enterText(field, text);
    await tapVisible(tester, find.text('Leer'));
  }

  testWidgets('empty inbox explains what to do', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    expect(find.text('No tienes movimientos por revisar'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('paste, see the item ready, approve it', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, _fixture('popular_consumo_tabs.txt'));

    expect(find.text('HELADOS DEMO PLAZA NORTE'), findsOneWidget);
    expect(find.byType(AmountText), findsOneWidget);
    expect(find.textContaining('Listo'), findsOneWidget);
    expect(find.text('Aprobar listos (1)'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(TextButton, 'Aprobar'));
    expect(find.text('HELADOS DEMO PLAZA NORTE'), findsNothing);
    final rows = await query(tester, () => db.select(db.transactions).get());
    expect(rows.single.amountMinor, 64998);
    await dispose(tester, db);
  });

  testWidgets('declined alert can only be discarded', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, _fixture('popular_declinada_doble.txt'));

    expect(find.textContaining('Declinada: no se registra'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Aprobar'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Editar'), findsNothing);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Descartar'));
    expect(find.text('Descartado'), findsOneWidget);
    expect(find.text('No tienes movimientos por revisar'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('damaged item shows as damaged with discard only', (tester) async {
    final db = await pumpApp(tester);
    await query(
      tester,
      () => db
          .into(db.pendingItems)
          .insert(
            PendingItemsCompanion.insert(
              id: 'bad',
              source: 'paste',
              payloadJson: '{"v":9}',
              confidenceBp: 0,
              dedupeHash: 'h',
              createdAt: 1,
            ),
          ),
    );
    await openInbox(tester);
    expect(find.textContaining('Dañado'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Aprobar'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Descartar'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('approve ready approves every ready item', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, 'Compra RD\$100.00 tarjeta ****1111 el 01/12/2026');
    await pasteText(tester, 'Compra RD\$200.00 tarjeta ****1111 el 02/12/2026');
    await tapVisible(tester, find.text('Aprobar listos (2)'));
    expect(find.text('2 aprobados'), findsOneWidget);
    final rows = await query(tester, () => db.select(db.transactions).get());
    expect(rows, hasLength(2));
    await dispose(tester, db);
  });

  testWidgets('text without amount shows a message and stays', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, 'hola, ¿cómo estás?');
    expect(find.text('No encontramos un monto en este texto'), findsOneWidget);
    expect(find.text('Leer'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('home card appears with pending items and opens the inbox', (tester) async {
    final db = await pumpApp(tester);
    expect(find.textContaining('por revisar'), findsNothing);
    await openInbox(tester);
    await pasteText(tester, _fixture('popular_consumo_tabs.txt'));
    await pasteText(tester, 'Compra RD\$200.00 tarjeta ****1111 el 02/12/2026');
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('2 movimientos por revisar'), findsOneWidget);
    await tapVisible(tester, find.text('2 movimientos por revisar'));
    expect(find.text('Aprobar listos (2)'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('edit opens the form and saving approves with the edit', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, _fixture('popular_consumo_tabs.txt'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Editar'));

    final amount = find.widgetWithText(TextField, 'Monto');
    expect(tester.widget<TextField>(amount).controller!.text, '649.98');
    await tester.enterText(amount, '700');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Guardar'));

    expect(find.text('No tienes movimientos por revisar'), findsOneWidget);
    final row = (await query(tester, () => db.select(db.transactions).get())).single;
    expect(row.amountMinor, 70000);
    expect(row.origin, 'paste');
    await dispose(tester, db);
  });

  testWidgets('undo discard still works after leaving the inbox', (tester) async {
    final db = await pumpApp(tester);
    await openInbox(tester);
    await pasteText(tester, _fixture('popular_consumo_tabs.txt'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Descartar'));
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Pendientes de revisión'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final row = await query(tester, () => db.select(db.pendingItems).getSingle());
    expect(row.status, 'pending');
    await dispose(tester, db);
  });
}
