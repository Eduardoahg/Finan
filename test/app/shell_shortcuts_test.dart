import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const searchHint = 'Buscar por descripción, cuenta, categoría o etiqueta';
  final searchBox = find.widgetWithText(TextField, searchHint);

  Future<AppDatabase> pumpApp(WidgetTester tester, {bool withAccount = true}) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    if (withAccount) {
      var saved = false;
      DriftAccountRepository(db, const Clock(), IdGenerator())
          .save(
            Account(
              id: '',
              name: 'Banco',
              type: AccountType.checking,
              currencyCode: 'DOP',
              openingBalanceMinor: 0,
              openingDate: DateTime(2026),
            ),
          )
          .then((_) => saved = true)
          .ignore();
      for (var i = 0; i < 50 && !saved; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(saved, isTrue);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> disposeApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue, reason: 'database should close');
  }

  bool searchHasFocus(WidgetTester tester) =>
      tester.widget<TextField>(searchBox).focusNode!.hasPrimaryFocus;

  testWidgets('/ opens the transactions search from another tab', (tester) async {
    final db = await pumpApp(tester);
    expect(searchBox, findsNothing);

    // Shift+7 on a Spanish keyboard: only the character says it is a slash.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit7, character: '/');
    await tester.pumpAndSettle();

    expect(searchHasFocus(tester), isTrue);

    // Again, with the tab already built and another one showing.
    await tester.tap(find.text('Reportes'));
    await tester.pumpAndSettle();
    expect(searchBox, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await tester.pumpAndSettle();
    expect(searchHasFocus(tester), isTrue);

    await disposeApp(tester, db);
  });

  testWidgets('/ is left to the text field while the user types', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('Movimientos').first);
    await tester.pumpAndSettle();
    await tester.tap(searchBox);
    await tester.pump();

    final handled = await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    expect(handled, isFalse);
    await tester.pumpAndSettle();
    expect(searchHasFocus(tester), isTrue);

    await disposeApp(tester, db);
  });

  testWidgets('/ without accounts only opens the tab', (tester) async {
    final db = await pumpApp(tester, withAccount: false);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await tester.pumpAndSettle();

    expect(find.text('Primero crea una cuenta'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await disposeApp(tester, db);
  });
}
