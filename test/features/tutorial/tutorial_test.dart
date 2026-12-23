import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/tutorial/data/tutorial_store.dart';
import 'package:finan_app/features/tutorial/domain/tutorial_step.dart';
import 'package:finan_app/features/tutorial/presentation/tutorial_overlay.dart';
import 'package:finan_app/features/tutorial/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeStore implements TutorialStore {
  FakeStore({this.wasSeen = false});
  bool wasSeen;

  @override
  Future<bool> seen() async => wasSeen;

  @override
  Future<void> markSeen() async => wasSeen = true;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const phone = Size(390, 800);
  const desktop = Size(1280, 800);

  final overlay = find.byType(TutorialOverlay);
  final next = find.text('Siguiente');
  final skip = find.text('Omitir');

  Future<AppDatabase> pumpApp(
    WidgetTester tester,
    FakeStore store, {
    Size size = phone,
    bool withAccount = false,
    double textScale = 1,
    bool locked = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          tutorialStoreProvider.overrideWithValue(store),
          if (locked) isAppLockedProvider.overrideWithValue(true),
        ],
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

  Rect? hole(WidgetTester tester) => tester.state<TutorialOverlayState>(overlay).target;

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('a first run is guided to its first account', (tester) async {
    final store = FakeStore();
    final db = await pumpApp(tester, store);
    expect(overlay, findsOneWidget);
    expect(hole(tester), isNull, reason: 'the welcome points at nothing');
    expect(store.wasSeen, isFalse);

    await tapOn(tester, find.text('Empezar'));
    for (var i = 1; i < TutorialStep.values.length - 1; i++) {
      expect(find.text('Paso $i de 8'), findsOneWidget);
      expect(hole(tester), isNotNull, reason: 'step $i points at a real button');
      await tapOn(tester, next);
    }
    expect(hole(tester)!.contains(tester.getCenter(find.text('Crear cuenta'))), isTrue);
    await tapOn(tester, find.text('Crear mi primera cuenta'));

    expect(store.wasSeen, isTrue);
    expect(find.text('Nueva cuenta'), findsWidgets);
    await disposeApp(tester, db);
  });

  testWidgets('who already has accounts ends at the "Nuevo" button', (tester) async {
    final store = FakeStore();
    final db = await pumpApp(tester, store, withAccount: true);
    await tapOn(tester, find.text('Empezar'));
    for (var i = 1; i < TutorialStep.values.length - 1; i++) {
      await tapOn(tester, next);
    }
    expect(hole(tester)!.contains(tester.getCenter(find.byType(FloatingActionButton))), isTrue);
    await tapOn(tester, find.text('Listo'));
    expect(overlay, findsNothing);
    expect(store.wasSeen, isTrue);
    await disposeApp(tester, db);
  });

  testWidgets('each step lights the button it talks about', (tester) async {
    for (final size in [phone, desktop]) {
      final db = await pumpApp(tester, FakeStore(), size: size, withAccount: true);
      await tapOn(tester, find.text('Empezar'));
      for (final label in [
        'Cuentas',
        'Movimientos',
        'Reportes',
        'Pendientes de revisión',
        'Otras opciones',
        'Configuración',
      ]) {
        final centers = [
          for (final e in find.text(label).evaluate())
            tester.getCenter(find.byElementPredicate((x) => x == e)),
        ];
        expect(centers.any(hole(tester)!.contains), isTrue, reason: '$label on $size');
        await tapOn(tester, next);
      }
      expect(
        hole(tester)!.contains(tester.getCenter(find.byIcon(Icons.visibility_outlined).first)),
        isTrue,
      );
      await disposeApp(tester, db);
    }
  });

  testWidgets('skipping counts as seen, and seen never shows by itself', (tester) async {
    final store = FakeStore();
    var db = await pumpApp(tester, store);
    await tapOn(tester, skip);
    expect(overlay, findsNothing);
    expect(store.wasSeen, isTrue);
    await disposeApp(tester, db);

    db = await pumpApp(tester, store);
    expect(overlay, findsNothing);
    await disposeApp(tester, db);
  });

  testWidgets('waits behind the PIN', (tester) async {
    final store = FakeStore();
    final db = await pumpApp(tester, store, locked: true);
    expect(overlay, findsNothing);
    expect(store.wasSeen, isFalse);
    await disposeApp(tester, db);
  });

  testWidgets('Settings shows it again', (tester) async {
    final db = await pumpApp(tester, FakeStore(wasSeen: true));
    await tapOn(tester, find.text('Más'));
    await tapOn(tester, find.text('Configuración'));
    await tester.scrollUntilVisible(
      find.text('Ver el tutorial'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapOn(tester, find.text('Ver el tutorial'));
    expect(overlay, findsOneWidget);
    await tapOn(tester, find.text('Empezar'));
    expect(find.text('Paso 1 de 8'), findsOneWidget);
    await disposeApp(tester, db);
  });

  testWidgets('tapping the lit button moves on; the dark part does nothing', (tester) async {
    final db = await pumpApp(tester, FakeStore(), withAccount: true);
    await tapOn(tester, find.text('Empezar'));
    await tester.tapAt(const Offset(195, 30));
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 8'), findsOneWidget);
    await tester.tapAt(hole(tester)!.center);
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 8'), findsOneWidget);
    await disposeApp(tester, db);
  });

  testWidgets('keyboard: arrows and Enter move, Esc skips, shortcuts wait', (tester) async {
    final db = await pumpApp(tester, FakeStore(), size: desktop, withAccount: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 8'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 8'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 8'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 8'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    await disposeApp(tester, db);
  });

  testWidgets('the Android back button goes one step back, then skips', (tester) async {
    final store = FakeStore();
    final db = await pumpApp(tester, store);
    await tapOn(tester, find.text('Empezar'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Empezar'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    expect(store.wasSeen, isTrue);
    await disposeApp(tester, db);
  });

  testWidgets('fits a small phone, one lying down and one with large text', (tester) async {
    for (final (size, scale) in const [
      (Size(320, 568), 1.3),
      (Size(640, 360), 1.0),
      (Size(390, 800), 2.0),
    ]) {
      final db = await pumpApp(tester, FakeStore(), size: size, textScale: scale);
      await tester.ensureVisible(find.text('Empezar'));
      await tapOn(tester, find.text('Empezar'));
      for (var i = 1; i < TutorialStep.values.length - 1; i++) {
        await tester.ensureVisible(next);
        await tester.pumpAndSettle();
        await tapOn(tester, next);
      }
      expect(find.text('Paso 8 de 8'), findsOneWidget, reason: '$size');
      expect(tester.takeException(), isNull);
      await disposeApp(tester, db);
    }
  });
}
