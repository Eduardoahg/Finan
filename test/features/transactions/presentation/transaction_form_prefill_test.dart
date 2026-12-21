import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/presentation/transaction_form_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('a prefill without an account starts on the first account', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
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
          home: TransactionFormPage(
            prefill: TransactionDraft(
              kind: TransactionKind.expense,
              accountId: '',
              amountMinor: 0,
              occurredAt: DateTime(2026, 12, 19, 12),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Banco · DOP'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
}
