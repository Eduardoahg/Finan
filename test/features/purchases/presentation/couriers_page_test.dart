import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> mount(WidgetTester tester, AppDatabase db) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FakeClock(DateTime(2026, 12, 12, 8))),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
  }

  Future<void> openPurchases(WidgetTester tester) async {
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otras opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compras en línea'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('purchases-settings')));
    await tester.pumpAndSettle();
  }

  testWidgets('add courier and see it listed', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await mount(tester, db);
    await openPurchases(tester);
    await tester.tap(find.text('Couriers'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes couriers'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Casillero Miami');
    await tester.enterText(find.widgetWithText(TextField, 'Precio por libra'), '3.50');
    await tester.enterText(find.widgetWithText(TextField, 'Cargo fijo por paquete'), '5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Casillero Miami'), findsOneWidget);
    expect(find.textContaining('US\$'), findsWidgets);
    await dispose(tester, db);
  });

  testWidgets('customs settings show defaults and save', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await mount(tester, db);
    await openPurchases(tester);

    expect(find.text('Ajustes de aduana'), findsOneWidget);
    expect(find.widgetWithText(TextField, '200.00'), findsOneWidget);
    expect(find.widgetWithText(TextField, '18'), findsOneWidget);
    expect(find.widgetWithText(TextField, '20'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '18'), '18.5');
    await tester.tap(find.text('Guardar ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes guardados'), findsOneWidget);

    final row = await () async {
      final d = db;
      var done = false;
      UserSettingsRow? r;
      d.select(d.userSettings).getSingle().then((v) {
        r = v;
        done = true;
      }).ignore();
      for (var i = 0; i < 50 && !done; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return r!;
    }();
    expect(row.customsItbisBp, 1850);
    expect(row.customsDutyBp, 2000);
    await dispose(tester, db);
  });
}
