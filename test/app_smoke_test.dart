import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> pumpApp(WidgetTester tester, AppDatabase db, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Unmounts the app and closes the DB inside the fake clock: Drift
  /// schedules its stream-cleanup timers in the test zone, so closing it
  /// with real async would wait forever.
  Future<void> disposeApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue, reason: 'database should close');
  }

  /// Runs a DB read while pumping the fake clock until it completes.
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

  testWidgets('create account and expense on a phone layout', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(400, 860));

    expect(find.text('Bienvenido a Finan'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Cartera');
    await tester.enterText(find.widgetWithText(TextField, 'Saldo inicial'), '1,000.50');
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo'), findsOneWidget);
    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '250.25');
    await tester.enterText(
      find.widgetWithText(TextField, 'Descripción (opcional)'),
      'Supermercado',
    );
    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Supermercado'), findsOneWidget);
    expect(find.textContaining('250.25'), findsWidgets);

    final row = await query(tester, () => db.select(db.transactions).getSingle());
    expect(row.amountMinor, 25025);
    expect(row.kind, 'expense');

    await tester.tap(find.text('Cuentas'));
    await tester.pumpAndSettle();
    expect(find.text('Cartera'), findsOneWidget);
    expect(find.textContaining('750.25'), findsOneWidget);

    await tester.tap(find.text('Reportes'));
    await tester.pumpAndSettle();
    expect(find.byType(BarChart), findsOneWidget);
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Respaldo e importación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Respaldo e importación'));
    await tester.pumpAndSettle();
    expect(find.text('Movimientos (CSV)'), findsOneWidget);

    // Switching tabs and coming back opens each tab at its start page.
    await tester.tap(find.text('Cuentas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(find.text('Movimientos (CSV)'), findsNothing);
    expect(find.text('Configuración'), findsOneWidget);

    await disposeApp(tester, db);
  });

  testWidgets('uses a navigation rail on wide screens', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(1280, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await disposeApp(tester, db);
  });

  testWidgets('desktop: dashboard, reports, table with detail and filters', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await query(tester, () async {
      const clock = Clock();
      final ids = IdGenerator();
      final accounts = DriftAccountRepository(db, clock, ids);
      final txs = DriftTransactionRepository(
        db,
        clock,
        ids,
        DriftCounterpartyRepository(db, clock, ids),
      );
      final saved = await accounts.save(
        Account(
          id: '',
          name: 'Banco',
          type: AccountType.checking,
          currencyCode: 'DOP',
          openingBalanceMinor: 100000,
          openingDate: DateTime(2026),
        ),
      );
      final bank = saved.valueOrNull!;
      final today = DateTime.now();
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 500000,
          occurredAt: today,
          description: 'Nómina',
        ),
      );
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: bank.id,
          amountMinor: 12000,
          occurredAt: today,
          description: 'Farmacia',
        ),
      );
      return true;
    });

    await pumpApp(tester, db, const Size(1440, 900));
    expect(find.text('Patrimonio neto'), findsOneWidget);

    await tester.tap(find.text('Reportes'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresos y gastos por mes'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);

    await tester.tap(find.text('Movimientos').first);
    await tester.pumpAndSettle();
    expect(find.byType(PaginatedDataTable), findsOneWidget);
    await tester.tap(find.text('Farmacia'));
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsOneWidget);

    await tester.tap(find.byTooltip('Filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Ingreso'));
    await tester.pump();
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Nómina'), findsOneWidget);
    expect(find.text('Farmacia'), findsNothing);
    await tester.tap(find.text('Quitar todos'));
    await tester.pumpAndSettle();
    expect(find.text('Farmacia'), findsWidgets);

    await disposeApp(tester, db);
  });
}
