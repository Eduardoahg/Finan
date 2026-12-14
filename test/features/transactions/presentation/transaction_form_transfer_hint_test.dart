import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/transactions/presentation/transaction_form_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _hint =
    'Si pagas a otra persona o comercio, regístralo como gasto. '
    '"Entre mis cuentas" es solo para mover dinero entre tus cuentas.';
const _helper = 'Escribe solo el nombre. No pongas números de cuenta ni claves.';

Future<void> _pump(WidgetTester tester, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> open(WidgetTester tester) async {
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
          home: const TransactionFormPage(),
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

  Future<void> pickMethod(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text('Método de pago (opcional)'));
    await tester.tap(find.text('Método de pago (opcional)'));
    await _pump(tester, 6);
    await tester.tap(find.text(label).last);
    await _pump(tester, 6);
  }

  testWidgets('segment says "Entre mis cuentas", not "Transferencia"', (tester) async {
    final db = await open(tester);
    expect(find.text('Entre mis cuentas'), findsOneWidget);
    expect(find.text('Transferencia'), findsNothing);
    await close(tester, db);
  });

  testWidgets('selecting it shows the hint; the button turns it into an expense', (tester) async {
    final db = await open(tester);
    expect(find.text(_hint), findsNothing);
    await tester.enterText(find.byType(TextField).first, '500');
    await tester.tap(find.text('Entre mis cuentas'));
    await _pump(tester, 6);
    expect(find.text(_hint), findsOneWidget);
    expect(find.text('Registrar como gasto'), findsOneWidget);

    await tester.ensureVisible(find.text('Registrar como gasto'));
    await tester.tap(find.text('Registrar como gasto'));
    await _pump(tester, 6);

    expect(find.text(_hint), findsNothing);
    expect(find.text('Registrar como gasto'), findsNothing);
    expect(find.text('Transferencia bancaria'), findsOneWidget);
    expect(find.text('Hacia la cuenta'), findsNothing);
    expect(find.text('500'), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('expense paid by bank transfer asks "Pagado a" with a helper', (tester) async {
    final db = await open(tester);
    await pickMethod(tester, 'Transferencia bancaria');
    expect(find.text('Pagado a (opcional)'), findsOneWidget);
    expect(find.text('Comercio (opcional)'), findsNothing);
    expect(find.text(_helper), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('expense paid in cash keeps "Comercio" and no helper', (tester) async {
    final db = await open(tester);
    await pickMethod(tester, 'Efectivo');
    expect(find.text('Comercio (opcional)'), findsOneWidget);
    expect(find.text('Pagado a (opcional)'), findsNothing);
    expect(find.text(_helper), findsNothing);
    await close(tester, db);
  });
}
