import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/categories/data/drift_category_repository.dart';
import 'package:finan_app/features/categories/domain/category.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_notification_capture.dart';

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

  Future<AppDatabase> pumpApp(WidgetTester tester, {FakeNotificationCapture? capture}) async {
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
          if (capture != null) notificationCaptureProvider.overrideWithValue(capture),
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

  Future<void> spendInShop(WidgetTester tester, AppDatabase db, String categoryName) =>
      query(tester, () async {
        final clock = _Clock();
        final ids = IdGenerator();
        final category = await DriftCategoryRepository(
          db,
          clock,
          ids,
        ).save(Category(id: '', kind: CategoryKind.expense, name: categoryName));
        final account = await db.select(db.accounts).getSingle();
        await DriftTransactionRepository(
          db,
          clock,
          ids,
          DriftCounterpartyRepository(db, clock, ids),
        ).save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: account.id,
            amountMinor: 500,
            occurredAt: DateTime(2026, 11, 1, 12),
            description: 'TIENDA DEMO',
            categoryId: (category as Ok<Category>).value.id,
          ),
        );
      });

  const shopAlert = 'Compra RD\$100.00 en TIENDA DEMO, tarjeta ****1111 el 01/12/2026';

  testWidgets('the suggested category shows and the form starts with it', (tester) async {
    final db = await pumpApp(tester);
    await spendInShop(tester, db, 'Antojos demo');
    await openInbox(tester);
    await pasteText(tester, shopAlert);

    expect(find.text('Categoría sugerida: Antojos demo'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Editar'));
    expect(find.text('Antojos demo'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Guardar'));

    final rows = await query(tester, () => db.select(db.transactions).get());
    final saved = rows.singleWhere((t) => t.origin == 'paste');
    expect(saved.categoryId, rows.singleWhere((t) => t.origin != 'paste').categoryId);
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

  Future<void> insertUnreadable(WidgetTester tester, AppDatabase db) => query(
    tester,
    () => db
        .into(db.pendingItems)
        .insert(
          PendingItemsCompanion.insert(
            id: 'unread',
            source: 'notification',
            payloadJson: '',
            confidenceBp: 0,
            dedupeHash: 'u',
            sourceRefHash: const Value('u'),
            createdAt: DateTime(2026, 12, 19, 15, 41).toUtc().millisecondsSinceEpoch,
            rawText: const Value('Consumo aprobado por 649.98 en HELADOS DEMO'),
            sourceLabel: const Value('Popular'),
          ),
        ),
  );

  testWidgets('the inbox hides the notifications entry when unsupported', (tester) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture(supported: false));
    await openInbox(tester);
    expect(find.byTooltip('Leer notificaciones'), findsNothing);
    await dispose(tester, db);
  });

  testWidgets('the notifications route redirects to the inbox when unsupported', (tester) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture(supported: false));
    await openInbox(tester);
    final context = tester.element(find.text('Pendientes de revisión').first);
    GoRouter.of(context).go('/more/inbox/notifications');
    await tester.pumpAndSettle();
    expect(find.text('Apps que Finan escucha'), findsNothing);
    expect(find.text('No tienes movimientos por revisar'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('the inbox opens the notification settings when supported', (tester) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture());
    await openInbox(tester);
    await tester.tap(find.byTooltip('Leer notificaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Apps que Finan escucha'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('an unreadable item shows its text, fill by hand and discard, and no undo', (
    tester,
  ) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture());
    await insertUnreadable(tester, db);
    await openInbox(tester);

    expect(find.text('No la entendí · Popular'), findsOneWidget);
    expect(find.textContaining('Consumo aprobado por 649.98'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Llenar a mano'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Aprobar'), findsNothing);
    expect(find.text('Aprobar listos (1)'), findsNothing);

    await tapVisible(tester, find.widgetWithText(TextButton, 'Descartar'));
    expect(find.text('Descartado'), findsOneWidget);
    expect(find.text('Deshacer'), findsNothing);
    final row = await query(tester, () => db.select(db.pendingItems).getSingle());
    expect(row.status, 'rejected');
    expect(row.rawText, isNull);
    await dispose(tester, db);
  });

  testWidgets('privacy mode hides the unreadable text', (tester) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture());
    await insertUnreadable(tester, db);
    final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
    container.read(privacyModeProvider.notifier).toggle();
    await openInbox(tester);

    expect(find.textContaining('Consumo aprobado'), findsNothing);
    expect(find.text('Texto oculto'), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('fill by hand opens the form with the notification date and the text on top', (
    tester,
  ) async {
    final db = await pumpApp(tester, capture: FakeNotificationCapture());
    await insertUnreadable(tester, db);
    await openInbox(tester);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Llenar a mano'));

    expect(find.text('Nuevo movimiento'), findsOneWidget);
    expect(find.textContaining('Consumo aprobado por 649.98'), findsOneWidget);
    expect(find.text(LocalDates.short(DateTime(2026, 12, 19))), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '649.98');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Guardar'));
    final tx = (await query(tester, () => db.select(db.transactions).get())).single;
    expect(tx.amountMinor, 64998);
    expect(tx.externalRef, 'notification|unread');
    expect(tx.origin, 'paste');
    expect(tx.occurredOn, '2026-12-19');
    final row = await query(tester, () => db.select(db.pendingItems).getSingle());
    expect(row.status, 'approved');
    expect(row.rawText, isNull);
    await dispose(tester, db);
  });

  group('a withdrawal and the wallet', () {
    const withdrawal = r'Retiro de RD$3,000.00 de su cuenta ****2222 el 19/12/2026';

    Future<String> addAccount(
      WidgetTester tester,
      AppDatabase db,
      String name,
      AccountType type, {
      String? last4,
    }) async {
      final r = await query(
        tester,
        () => DriftAccountRepository(db, _Clock(), IdGenerator()).save(
          Account(
            id: '',
            name: name,
            type: type,
            currencyCode: 'DOP',
            openingBalanceMinor: 0,
            openingDate: DateTime(2026, 1),
            last4: last4,
          ),
        ),
      );
      return (r as Ok<Account>).value.id;
    }

    testWidgets('offers to create it, and then waits for approval', (tester) async {
      final db = await pumpApp(tester);
      final bank = await addAccount(tester, db, 'Banco Demo', AccountType.checking, last4: '2222');
      await openInbox(tester);
      await pasteText(tester, withdrawal);

      expect(find.textContaining('Falta cuenta destino'), findsOneWidget);
      expect(find.text('Elegir cartera'), findsNothing);
      await tapVisible(tester, find.text('Crear Cartera/monedero'));
      expect(find.textContaining('Empieza con saldo 0'), findsOneWidget);
      await tapVisible(tester, find.text('Entendido'));

      expect(find.textContaining('Entrará a Cartera/monedero'), findsOneWidget);
      expect(find.text('Crear Cartera/monedero'), findsNothing);
      expect(await query(tester, () => db.select(db.transactions).get()), isEmpty);
      final wallet = await query(
        tester,
        () => (db.select(db.accounts)..where((a) => a.type.equals('cash'))).getSingle(),
      );
      expect(wallet.name, 'Cartera/monedero');
      expect(wallet.openingBalanceMinor, 0);
      expect(wallet.openingDate, '2026-12-19');

      await tapVisible(tester, find.widgetWithText(TextButton, 'Aprobar'));
      final tx = (await query(tester, () => db.select(db.transactions).get())).single;
      expect((tx.kind, tx.accountId, tx.toAccountId), ('transfer', bank, wallet.id));
      await dispose(tester, db);
    });

    testWidgets('two quick taps create one wallet and approve nothing', (tester) async {
      final db = await pumpApp(tester);
      await addAccount(tester, db, 'Banco Demo', AccountType.checking, last4: '2222');
      await openInbox(tester);
      await pasteText(tester, withdrawal);
      final at = tester.getCenter(find.text('Crear Cartera/monedero'));
      for (var i = 0; i < 12; i++) {
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 10));
      }
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Entendido'));
      final accounts = await query(tester, () => db.select(db.accounts).get());
      expect(accounts.where((a) => a.type == 'cash'), hasLength(1));
      expect(await query(tester, () => db.select(db.transactions).get()), isEmpty);
      await dispose(tester, db);
    });

    testWidgets('a taken name gets the currency', (tester) async {
      final db = await pumpApp(tester);
      await addAccount(tester, db, 'Cartera/monedero', AccountType.savings);
      await openInbox(tester);
      await pasteText(tester, withdrawal);
      await tapVisible(tester, find.text('Crear Cartera/monedero'));
      await tapVisible(tester, find.text('Entendido'));
      expect(find.textContaining('Entrará a Cartera/monedero DOP'), findsOneWidget);
      await dispose(tester, db);
    });

    testWidgets('editing one with unknown digits starts from the bank', (tester) async {
      final db = await pumpApp(tester);
      final wallet = await addAccount(tester, db, 'Alcancía', AccountType.cash);
      final bank = await addAccount(tester, db, 'Banco Demo', AccountType.checking);
      await openInbox(tester);
      await pasteText(tester, withdrawal);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Editar'));
      await tapVisible(tester, find.text('Guardar'));
      final tx = (await query(tester, () => db.select(db.transactions).get())).single;
      expect((tx.kind, tx.accountId, tx.toAccountId), ('transfer', bank, wallet));
      await dispose(tester, db);
    });

    testWidgets('editing one without a bank account leaves the origin empty', (tester) async {
      final db = await pumpApp(tester);
      await addAccount(tester, db, 'Cartera', AccountType.cash);
      await openInbox(tester);
      await pasteText(tester, withdrawal);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Editar'));
      expect(find.widgetWithText(TextField, '3000.00'), findsOneWidget);
      await tapVisible(tester, find.text('Guardar'));
      expect(find.text('Selecciona una cuenta'), findsOneWidget);
      expect(await query(tester, () => db.select(db.transactions).get()), isEmpty);
      await dispose(tester, db);
    });

    testWidgets('with several, choosing one keeps it for the next', (tester) async {
      final db = await pumpApp(tester);
      await addAccount(tester, db, 'Banco Demo', AccountType.checking, last4: '2222');
      await addAccount(tester, db, 'Caja', AccountType.cash);
      await addAccount(tester, db, 'Cartera', AccountType.cash);
      await openInbox(tester);
      await pasteText(tester, withdrawal);

      expect(find.text('Crear Cartera/monedero'), findsNothing);
      await tapVisible(tester, find.text('Elegir cartera'));
      await tapVisible(tester, find.widgetWithText(SimpleDialogOption, 'Cartera'));
      expect(find.textContaining('Entrará a Cartera'), findsOneWidget);

      await pasteText(tester, withdrawal.replaceAll('3,000', '500'));
      expect(find.textContaining('Entrará a Cartera'), findsNWidgets(2));
      expect(find.text('Elegir cartera'), findsNothing);
      await dispose(tester, db);
    });
  });
}
