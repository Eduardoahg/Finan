import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/recurring/presentation/recurring_rule_form_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _hint = '¿Le pagaste a alguien por transferencia? Regístralo como gasto.';
const _helper =
    'Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste.';

Future<void> _pump(WidgetTester tester, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    for (final (id, name) in const [('a1', 'Banco'), ('a2', 'Ahorro')]) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              createdAt: 1,
              updatedAt: 1,
              name: name,
              type: 'checking',
              currencyCode: 'DOP',
              openingDate: '2026-12-01',
            ),
          );
    }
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
          home: const RecurringRuleFormPage(),
        ),
      ),
    );
    await _pump(tester);
    return db;
  }

  Future<void> close(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  }

  testWidgets('segment says "Entre mis cuentas", not "Transferencia"', (tester) async {
    final db = await open(tester);
    expect(find.text('Entre mis cuentas'), findsOneWidget);
    expect(find.text('Transferencia'), findsNothing);
    expect(find.text(_helper), findsNothing);
    await close(tester, db);
  });

  testWidgets('the hint turns the rule into an expense and keeps the amount', (tester) async {
    final db = await open(tester);
    expect(find.text(_hint), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '500');
    await tester.tap(find.text('Entre mis cuentas'));
    await _pump(tester, 6);
    expect(find.text(_hint), findsOneWidget);
    expect(find.text('Hacia la cuenta'), findsOneWidget);

    await tester.tap(find.text('Registrar como gasto'));
    await _pump(tester, 6);

    expect(find.text(_hint), findsNothing);
    expect(find.text('Hacia la cuenta'), findsNothing);
    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text(_helper), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    await close(tester, db);
  });
}
