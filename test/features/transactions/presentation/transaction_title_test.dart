import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/presentation/transaction_detail_panel.dart';
import 'package:finan_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finan_app/features/transactions/presentation/transactions_table.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntry _entry(
  String id, {
  TransactionKind kind = TransactionKind.expense,
  String description = '',
  String? categoryId,
  String? counterparty,
}) => TransactionEntry(
  id: id,
  kind: kind,
  status: TransactionStatus.cleared,
  occurredAt: DateTime(2026, 12, 1, 12),
  accountId: 'a',
  amountMinor: 500,
  currencyCode: 'DOP',
  fxRateE8: 100000000,
  baseAmountMinor: 500,
  origin: TransactionOrigin.manual,
  description: description,
  categoryId: categoryId,
  counterpartyName: counterparty,
);

/// A movement has the same name on the phone (tile) and on a wide screen
/// (table and detail panel).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late String foodId;

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester) async {
    db = AppDatabase(NativeDatabase.memory());
    List<CategoryRow>? rows;
    db.select(db.categories).get().then((r) => rows = r).ignore();
    for (var i = 0; i < 20 && rows == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    foodId = rows!.firstWhere((c) => c.name == 'Comida').id;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    db.close().ignore();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('an expense without description is named alike everywhere', (tester) async {
    await open(tester);
    final e = _entry('1', categoryId: foodId, counterparty: 'Colmado');

    await pump(tester, TransactionTile(entry: e));
    expect(find.text('Comida'), findsOneWidget);

    await pump(tester, TransactionDetailPanel(entry: e, onDelete: () {}, onClose: () {}));
    // The title and the category row.
    expect(find.text('Comida'), findsNWidgets(2));
    expect(find.text('Gasto'), findsOneWidget);

    await pump(tester, TransactionsTable(entries: [e], selectedId: null, onSelect: (_) {}));
    expect(find.text('Comida · Colmado'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a balance adjustment too', (tester) async {
    await open(tester);
    final e = _entry('1', kind: TransactionKind.adjustment);
    for (final view in <Widget>[
      TransactionTile(entry: e),
      TransactionDetailPanel(entry: e, onDelete: () {}, onClose: () {}),
      TransactionsTable(entries: [e], selectedId: null, onSelect: (_) {}),
    ]) {
      await pump(tester, view);
      expect(find.text('Ajuste de saldo'), findsWidgets);
    }
    await close(tester);
  });

  testWidgets('the table keeps the order of movements of the same instant', (tester) async {
    await open(tester);
    final entries = [for (var i = 0; i < 60; i++) _entry('$i', description: 'Mov $i')];
    await pump(tester, TransactionsTable(entries: entries, selectedId: null, onSelect: (_) {}));
    final shown = [for (final t in tester.widgetList<Text>(find.textContaining('Mov '))) t.data];
    expect(shown, [for (var i = 0; i < 25; i++) 'Mov $i']);
    await close(tester);
  });
}
