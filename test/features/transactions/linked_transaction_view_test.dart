import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/transactions/presentation/transaction_form_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('loan-linked movement opens read-only with a notice', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    const accountsSeed = [('loan-acc', 'Hipoteca', 'loanPayable'), ('pay', 'Banco', 'checking')];
    for (final (id, name, type) in accountsSeed) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              createdAt: 1,
              updatedAt: 1,
              name: name,
              type: type,
              currencyCode: 'DOP',
              openingDate: '2026-12-01',
            ),
          );
    }
    await db.customStatement(
      'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
      'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
      "frequency) VALUES ('loan1', 1, 1, 'Prestamo', 'payable', 'loan-acc', 1000, "
      "'DOP', 0, 'none', '2026-12-01', 'monthly')",
    );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx1',
            createdAt: 1,
            updatedAt: 1,
            kind: 'transfer',
            status: const Value('cleared'),
            occurredAt: DateTime(2026, 12, 1, 12).millisecondsSinceEpoch,
            occurredOn: '2026-12-01',
            accountId: 'loan-acc',
            amountMinor: 120000,
            currencyCode: 'DOP',
            toAccountId: const Value('pay'),
            toAmountMinor: const Value(120000),
            toCurrencyCode: const Value('DOP'),
            fxRateE8: 100000000,
            baseAmountMinor: 120000,
            origin: const Value('manual'),
            description: const Value('Hipoteca'),
            loanId: const Value('loan1'),
          ),
        );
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
          home: const TransactionFormPage(transactionId: 'tx1'),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      find.text('Este movimiento pertenece a un préstamo. Se modifica desde el préstamo.'),
      findsOneWidget,
    );
    expect(find.text('Hipoteca → Banco'), findsOneWidget);
    expect(find.text('Guardar'), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.byType(TextField), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
}
