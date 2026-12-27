import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/categories/domain/category.dart';
import 'package:finan_app/features/categories/presentation/category_picker.dart';
import 'package:finan_app/features/recurring/presentation/recurring_category_field.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  ({String? id})? result;
  var resultSet = false;
  String? fieldValue;

  Future<void> insertCategory(
    String id,
    String name, {
    String kind = 'expense',
    String? parentId,
    bool archived = false,
  }) => db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: id,
          createdAt: 1,
          updatedAt: 1,
          kind: kind,
          name: name,
          parentId: parentId == null ? const Value.absent() : Value(parentId),
          isArchived: Value(archived),
        ),
      );

  Future<void> insertExpense(String cat, int at) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: 't$at',
          createdAt: at,
          updatedAt: at,
          kind: 'expense',
          occurredAt: at,
          occurredOn: '2026-12-01',
          accountId: 'a1',
          amountMinor: 100,
          currencyCode: 'DOP',
          fxRateE8: 100000000,
          baseAmountMinor: 100,
          categoryId: Value(cat),
          origin: const Value('manual'),
        ),
      );

  Future<void> open(WidgetTester tester, {Size size = const Size(400, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    result = null;
    resultSet = false;
    fieldValue = 'keep';
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'a1',
            createdAt: 1,
            updatedAt: 1,
            name: 'Banco',
            type: 'checking',
            currencyCode: 'DOP',
            openingDate: '2026-12-01',
          ),
        );
    // The DB seeds default categories on creation; start from a clean slate.
    await db.delete(db.categories).go();
    await insertCategory('food', 'Comida');
    await insertCategory('super', 'Supermercado', parentId: 'food');
    await insertCategory('fun', 'Ocio');
    await insertCategory('old', 'Vieja', archived: true);
    await insertCategory('pay', 'Sueldo', kind: 'income');
    await insertExpense('fun', 100);
    await insertExpense('food', 200);
    await insertExpense('old', 300);
    await insertExpense('pay', 400);
  }

  Future<void> pumpHost(WidgetTester tester, {String? selectedId}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () async {
                      result = await showCategoryPicker(
                        context,
                        kind: CategoryKind.expense,
                        txKind: TransactionKind.expense,
                        selectedId: selectedId,
                      );
                      resultSet = true;
                    },
                    child: const Text('open'),
                  ),
                  CategoryPickerField(
                    kind: CategoryKind.expense,
                    txKind: TransactionKind.expense,
                    value: fieldValue,
                    onChanged: (v) => fieldValue = v,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _pump(tester);
    await tester.tap(find.text('open'));
    await _pump(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
  }

  testWidgets('search folds case and accents and also matches children', (tester) async {
    await open(tester);
    await pumpHost(tester);
    expect(find.text('Ocio'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'COMÍ');
    await _pump(tester, 4);
    expect(find.text('Comida'), findsOneWidget);
    expect(find.text('Ocio'), findsNothing);

    await tester.enterText(find.byType(TextField), 'supermer');
    await _pump(tester, 4);
    expect(find.text('Comida'), findsOneWidget);
    expect(find.text('Ocio'), findsNothing);
    await close(tester);
  });

  testWidgets('recents are ordered and limited to live categories of the kind', (tester) async {
    await open(tester);
    await pumpHost(tester);
    final chips = find.byType(ChoiceChip);
    expect(chips, findsNWidgets(2));
    final labels = [for (final w in tester.widgetList<ChoiceChip>(chips)) ((w.label) as Text).data];
    expect(labels, ['Comida', 'Ocio']);
    expect(find.text('Vieja'), findsNothing);
    expect(find.text('Sueldo'), findsNothing);
    await close(tester);
  });

  bool chipSelected(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

  bool tileSelected(WidgetTester tester, String label) => tester
      .widgetList<Semantics>(
        find.ancestor(
          of: find.descendant(of: find.byType(GridView), matching: find.text(label)),
          matching: find.byType(Semantics),
        ),
      )
      .any((s) => s.properties.selected ?? false);

  testWidgets('the current category is marked in recents, grid and children', (tester) async {
    await open(tester);
    await pumpHost(tester, selectedId: 'fun');
    expect(chipSelected(tester, 'Ocio'), isTrue);
    expect(chipSelected(tester, 'Comida'), isFalse);
    expect(tileSelected(tester, 'Ocio'), isTrue);
    expect(tileSelected(tester, 'Comida'), isFalse);
    expect(
      tester.widget<ListTile>(find.widgetWithText(ListTile, 'Sin categoría')).selected,
      isFalse,
    );
    await close(tester);
  });

  testWidgets('a selected child marks its parent tile and its own chip', (tester) async {
    await open(tester);
    await pumpHost(tester, selectedId: 'super');
    expect(tileSelected(tester, 'Comida'), isTrue);
    expect(tileSelected(tester, 'Ocio'), isFalse);
    await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text('Comida')));
    await _pump(tester, 4);
    expect(chipSelected(tester, 'Supermercado'), isTrue);
    expect(chipSelected(tester, 'Comida (general)'), isFalse);
    await close(tester);
  });

  testWidgets('tapping a root without children returns its id', (tester) async {
    await open(tester);
    await pumpHost(tester);
    await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text('Ocio')));
    await _pump(tester);
    expect(resultSet, isTrue);
    expect(result?.id, 'fun');
    await close(tester);
  });

  testWidgets('root with children offers general chip and children', (tester) async {
    await open(tester);
    await pumpHost(tester);
    await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text('Comida')));
    await _pump(tester, 4);
    expect(find.text('Comida (general)'), findsOneWidget);
    await tester.tap(find.text('Supermercado'));
    await _pump(tester);
    expect(result?.id, 'super');
    await close(tester);
  });

  testWidgets('general chip returns the root id', (tester) async {
    await open(tester);
    await pumpHost(tester);
    await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text('Comida')));
    await _pump(tester, 4);
    await tester.tap(find.text('Comida (general)'));
    await _pump(tester);
    expect(result?.id, 'food');
    await close(tester);
  });

  testWidgets('"Sin categoría" returns a null id', (tester) async {
    await open(tester);
    await pumpHost(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Sin categoría'));
    await _pump(tester);
    expect(resultSet, isTrue);
    expect(result, isNotNull);
    expect(result!.id, isNull);
    await close(tester);
  });

  testWidgets('dismissing returns null and the field keeps its value', (tester) async {
    await open(tester);
    await pumpHost(tester);
    await tester.tapAt(const Offset(200, 20));
    await _pump(tester);
    expect(resultSet, isTrue);
    expect(result, isNull);
    expect(fieldValue, 'keep');
    await close(tester);
  });

  testWidgets('field opens a dialog on wide screens and keeps value on dismiss', (tester) async {
    await open(tester, size: const Size(1000, 800));
    await pumpHost(tester);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await _pump(tester);
    expect(result, isNull);
    expect(fieldValue, 'keep');
    await close(tester);
  });

  testWidgets('a saved category that was archived later is still named', (tester) async {
    await open(tester);
    fieldValue = 'old';
    await pumpHost(tester);
    expect(
      find.descendant(of: find.byType(CategoryPickerField), matching: find.text('Vieja')),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('the rule form also names an archived category, but offers it to no other', (
    tester,
  ) async {
    await open(tester);
    Widget host(String? value) => ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: RecurringCategoryField(kind: CategoryKind.expense, value: value, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpWidget(host('old'));
    await _pump(tester);
    DropdownButton<String?> button() =>
        tester.widget<DropdownButton<String?>>(find.byType(DropdownButton<String?>));
    expect(button().value, 'old');

    await tester.pumpWidget(host('fun'));
    await _pump(tester);
    expect(button().value, 'fun');
    expect(button().items!.map((i) => i.value), isNot(contains('old')));
    await close(tester);
  });
}
