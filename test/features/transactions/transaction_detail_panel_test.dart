import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/presentation/transaction_detail_panel.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntry _entry({String? loanId}) => TransactionEntry(
  id: 'tx1',
  kind: TransactionKind.transfer,
  status: TransactionStatus.cleared,
  occurredAt: DateTime(2026, 12, 1, 12),
  accountId: 'loan-acc',
  amountMinor: 120000,
  currencyCode: 'DOP',
  fxRateE8: 100000000,
  baseAmountMinor: 120000,
  origin: TransactionOrigin.manual,
  toAccountId: 'pay',
  toAmountMinor: 120000,
  toCurrencyCode: 'DOP',
  description: 'Hipoteca',
  loanId: loanId,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> pumpPanel(WidgetTester tester, AppDatabase db, TransactionEntry entry) async {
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
            body: SingleChildScrollView(
              child: TransactionDetailPanel(entry: entry, onDelete: () {}, onClose: () {}),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> dispose(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  }

  testWidgets('loan movement: no edit, delete or make-recurring; shows the notice', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpPanel(tester, db, _entry(loanId: 'loan1'));

    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Hacer recurrente'), findsNothing);
    expect(
      find.text('Este movimiento pertenece a un préstamo. Se modifica desde el préstamo.'),
      findsOneWidget,
    );
    await dispose(tester, db);
  });

  testWidgets('regular movement keeps edit, delete and make-recurring', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await pumpPanel(tester, db, _entry());

    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Eliminar'), findsOneWidget);
    expect(find.text('Hacer recurrente'), findsOneWidget);
    await dispose(tester, db);
  });
}
