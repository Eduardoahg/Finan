import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/shortcut_strip.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Clock extends Clock {
  @override
  DateTime now() => DateTime(2026, 12, 21, 9);

  @override
  int nowUtcMs() => now().toUtc().millisecondsSinceEpoch;
}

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

  Future<AppDatabase> pumpApp(WidgetTester tester, {int pending = 0, double width = 500}) async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _Clock();
    await query(
      tester,
      () => DriftAccountRepository(db, clock, IdGenerator()).save(
        Account(
          id: '',
          name: 'Billetera',
          type: AccountType.cash,
          currencyCode: 'DOP',
          openingBalanceMinor: 0,
          openingDate: DateTime(2026, 1),
        ),
      ),
    );
    tester.view.physicalSize = Size(width, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          pendingCountProvider.overrideWith((ref) => Stream.value(pending)),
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

  Future<void> go(WidgetTester tester, String location) async {
    ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider)
        .go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.descendant(of: find.byType(ShortcutStrip), matching: find.text(label));
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('Más shows the inbox and the two sub-menus', (tester) async {
    final db = await pumpApp(tester, pending: 2);
    await go(tester, Routes.more);
    expect(find.text('Pendientes de revisión'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Otras opciones'), findsOneWidget);
    expect(find.text('Configuración'), findsOneWidget);
    expect(find.text('Categorías'), findsNothing);
    expect(find.text('Preferencias'), findsNothing);
    await dispose(tester, db);
  });

  testWidgets('Otras opciones lists the organizing features', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.more);
    await tester.tap(find.text('Otras opciones'));
    await tester.pumpAndSettle();
    for (final title in [
      'Categorías',
      'Fuentes de ingreso',
      'Recurrencias',
      'Préstamos',
      'Metas',
      'Compras en línea',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('Preferencias'), findsNothing);
    await tester.tap(find.text('Metas'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('Configuración lists the app settings', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.more);
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    for (final title in [
      'Seguridad',
      'Preferencias',
      'Tasas de cambio',
      'Respaldo e importación',
      'Ocultar montos',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('Categorías'), findsNothing);
    await dispose(tester, db);
  });

  testWidgets('Movimientos has shortcuts, with the pending count', (tester) async {
    final db = await pumpApp(tester, pending: 3);
    await go(tester, Routes.transactions);
    final strip = find.byType(ShortcutStrip);
    expect(strip, findsOneWidget);
    for (final label in [
      'Pendientes',
      'Recurrencias',
      'Compras en línea',
      'Categorías',
      'Fuentes de ingreso',
    ]) {
      expect(find.descendant(of: strip, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: strip, matching: find.text('3')), findsOneWidget);

    await tapChip(tester, 'Recurrencias');
    expect(find.text('Recurrencias'), findsWidgets);
    expect(find.byType(ShortcutStrip), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ShortcutStrip), findsOneWidget);
    await dispose(tester, db);
  });

  testWidgets('each Movimientos shortcut opens its screen', (tester) async {
    final db = await pumpApp(tester);
    final router = ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider);
    final targets = {
      'Pendientes': Routes.inbox,
      'Recurrencias': Routes.recurring,
      'Compras en línea': Routes.purchases,
      'Categorías': Routes.categories,
      'Fuentes de ingreso': Routes.incomeSources,
    };
    for (final MapEntry(key: label, value: route) in targets.entries) {
      await go(tester, Routes.transactions);
      await tapChip(tester, label);
      expect(router.state.uri.path, route, reason: label);
    }
    await dispose(tester, db);
  });

  testWidgets('without pending items the chip shows no count', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.transactions);
    final strip = find.byType(ShortcutStrip);
    expect(find.descendant(of: strip, matching: find.byType(Badge)), findsNothing);
    await dispose(tester, db);
  });

  // From 1024 the sidebar has them: see accounts_page_wide_test.
  testWidgets('Cuentas has Préstamos and Metas shortcuts', (tester) async {
    final db = await pumpApp(tester, width: 1000);
    await go(tester, Routes.accounts);
    final strip = find.byType(ShortcutStrip);
    expect(find.descendant(of: strip, matching: find.text('Préstamos')), findsOneWidget);
    expect(find.descendant(of: strip, matching: find.text('Metas')), findsOneWidget);
    final router = ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider);
    await tapChip(tester, 'Préstamos');
    expect(router.state.uri.path, Routes.loans);
    await go(tester, Routes.accounts);
    await tapChip(tester, 'Metas');
    expect(router.state.uri.path, Routes.goals);
    await dispose(tester, db);
  });
}
