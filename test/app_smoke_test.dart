import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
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

    expect(find.text('Primero crea una cuenta'), findsOneWidget);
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

    await disposeApp(tester, db);
  });

  testWidgets('uses a navigation rail on wide screens', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpApp(tester, db, const Size(1280, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await disposeApp(tester, db);
  });
}
