import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_colors.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/app_icons.dart';
import 'package:finan_app/core/widgets/icon_picker.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/appearance/data/appearance_store.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/appearance/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/supabase/memory_key_value_store.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> query(WidgetTester tester, Future<void> Function() body) async {
    var done = false;
    body().then((_) => done = true).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue);
  }

  Future<AppDatabase> pumpApp(
    WidgetTester tester, {
    double width = 400,
    Appearance look = Appearance.original,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    await query(
      tester,
      () => DriftAccountRepository(db, const Clock(), IdGenerator()).save(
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
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          initialAppearanceProvider.overrideWithValue(look),
          appearanceStoreProvider.overrideWithValue(AppearanceStore(MemoryKeyValueStore())),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> go(WidgetTester tester, String location) async {
    ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider)
        .go(location);
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, db.close);
  }

  double top(WidgetTester tester, String label) => tester.getTopLeft(find.text(label)).dy;

  testWidgets('home shows the chosen cards in the chosen order', (tester) async {
    final db = await pumpApp(tester);
    expect(top(tester, 'Patrimonio neto'), lessThan(top(tester, 'Balance del mes')));

    await tester.tap(find.text('Personalizar Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bajar Patrimonio neto'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Por tipo de cuenta'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await go(tester, Routes.home);
    expect(top(tester, 'Patrimonio neto'), greaterThan(top(tester, 'Balance del mes')));
    expect(find.text('Por tipo de cuenta (DOP)'), findsNothing);
    await dispose(tester, db);
  });

  testWidgets('on desktop every card fills its column', (tester) async {
    final db = await pumpApp(tester, width: 1300);
    double width(String label) =>
        tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(Card))).width;
    expect(width('Ingresos y gastos, últimos 6 meses'), width('Movimientos recientes'));
    await dispose(tester, db);
  });

  testWidgets('hiding every card still leaves the way back, on phone and desktop', (tester) async {
    for (final width in [400.0, 1300.0]) {
      final db = await pumpApp(
        tester,
        width: width,
        look: Appearance(hidden: HomeSection.values.toSet()),
      );
      expect(find.text('Patrimonio neto'), findsNothing);
      expect(find.text('Personalizar Inicio'), findsOneWidget);
      await dispose(tester, db);
    }
  });

  testWidgets('hiding loan alerts says where overdue installments stay', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.appearance);
    const note = 'Las cuotas vencidas ya no saldrán en Inicio. Míralas en Préstamos.';
    expect(find.text(note), findsNothing);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Avisos de préstamos y ahorros'));
    await tester.pumpAndSettle();
    expect(find.text(note), findsOneWidget);
    await tester.tap(find.text('Volver a lo original'));
    await tester.pumpAndSettle();
    expect(find.text(note), findsNothing);
    await dispose(tester, db);
  });

  testWidgets('the accent changes the app and not the income green', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.appearance);
    ThemeData theme() => Theme.of(tester.element(find.text('Color de la app')));
    final before = theme();
    await tester.tap(find.byKey(const ValueKey('color-ocean')));
    await tester.pumpAndSettle();
    final colors = theme().extension<FinanColors>()!;
    expect(theme().colorScheme.primary, colors.accents['ocean']);
    expect(colors.income, before.extension<FinanColors>()!.income);

    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(theme().brightness, Brightness.dark);
    expect(theme().colorScheme.primary, FinanColors.dark.accents['ocean']);
    await dispose(tester, db);
  });

  testWidgets('a category takes one of the new colors and icons', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.categories);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Colmado');
    await tester.tap(find.byKey(const ValueKey('color-lavender')));
    await tester.ensureVisible(find.byTooltip('Supermercado'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Supermercado'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final rows = <CategoryRow>[];
    await query(tester, () async {
      rows.addAll(await (db.select(db.categories)..where((c) => c.name.equals('Colmado'))).get());
    });
    expect((rows.single.colorToken, rows.single.icon), ('lavender', 'groceries'));
    await dispose(tester, db);
  });

  testWidgets('a subcategory starts like its category and takes its own look', (tester) async {
    final db = await pumpApp(tester);
    await go(tester, Routes.categories);
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar subcategoría'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Colmado');
    await tester.tap(find.byKey(const ValueKey('color-lavender')));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    late CategoryRow child;
    late CategoryRow parent;
    await query(tester, () async {
      child = await (db.select(db.categories)..where((c) => c.name.equals('Colmado'))).getSingle();
      parent = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(child.parentId!))).getSingle();
    });
    expect((child.colorToken, child.icon), ('lavender', parent.icon));
    await dispose(tester, db);
  });

  testWidgets('an account takes an icon and gives it back', (tester) async {
    final db = await pumpApp(tester);
    Future<String?> icon() async {
      String? value;
      await query(tester, () async => value = (await db.select(db.accounts).getSingle()).icon);
      return value;
    }

    late String id;
    await query(tester, () async => id = (await db.select(db.accounts).getSingle()).id);
    for (final (pick, saved) in [('Mascotas', 'pets'), ('Ícono original', null)]) {
      await go(tester, Routes.editAccount(id));
      await tester.tap(find.byType(IconField));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(pick));
      await tester.pumpAndSettle();
      expect(find.text(pick), findsOneWidget);
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await icon(), saved);
      await go(tester, Routes.accounts);
      expect(find.byIcon(AppIcons.byKey['pets']!), saved == null ? findsNothing : findsWidgets);
    }
    await dispose(tester, db);
  });

  test('every color and icon has its own Spanish name', () {
    final l10n = lookupAppLocalizations(const Locale('es'));
    final colors = {
      ...FinanColors.paletteTokens,
      ...FinanColors.accentTokens,
    }.map(l10n.colorName).toList();
    expect(colors, isNot(contains(l10n.colorName('?'))));
    expect(colors.toSet(), hasLength(colors.length));
    final icons = AppIcons.byKey.keys.map(l10n.iconName).toList();
    expect(icons, isNot(contains(l10n.iconName('?'))));
    expect(icons.toSet(), hasLength(icons.length));
  });
}
