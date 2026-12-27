import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/accounts/presentation/account_detail_page.dart';
import 'package:finan_app/features/transactions/presentation/transactions_page.dart';
import 'package:finan_app/features/transactions/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Two rows per step instead of thousands.
class _SmallLimit extends TransactionListLimit {
  @override
  int build({String? accountId}) => 2;

  @override
  void more() => state += 2;
}

Future<void> _pump(WidgetTester tester, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await _pump(tester, 4);
    await tester.tap(finder);
    await _pump(tester);
  }

  /// Opens [home] with [count] expenses, "Gasto 1" being the oldest.
  Future<AppDatabase> open(
    WidgetTester tester,
    Widget home, {
    required int count,
    Size size = const Size(500, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'a',
            createdAt: 1,
            updatedAt: 1,
            name: 'Banco',
            type: 'checking',
            currencyCode: 'DOP',
            openingDate: '2026-12-01',
          ),
        );
    for (var i = 1; i <= count; i++) {
      await db.customStatement(
        'INSERT INTO transactions (id, created_at, updated_at, kind, occurred_at, occurred_on, '
        'account_id, amount_minor, currency_code, fx_rate_e8, base_amount_minor, description) '
        "VALUES (?, 1, 1, 'expense', ?, ?, 'a', 100, 'DOP', 100000000, 100, ?)",
        ['t$i', DateTime(2026, 12, i, 12).millisecondsSinceEpoch, '2026-12-0$i', 'Gasto $i'],
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          transactionListLimitProvider.overrideWith2((_) => _SmallLimit()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: home,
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

  for (final (name, size) in const [('phone', Size(500, 1600)), ('wide', Size(1100, 1600))]) {
    testWidgets('the list says it was cut and loads the older ones ($name)', (tester) async {
      final db = await open(tester, const TransactionsPage(), count: 3, size: size);
      expect(find.text('Gasto 3'), findsOneWidget);
      expect(find.text('Gasto 1'), findsNothing);
      expect(find.text('Se muestran los 2 movimientos más recientes.'), findsOneWidget);

      await tap(tester, find.text('Mostrar más'));
      expect(find.text('Gasto 1'), findsOneWidget);
      expect(find.text('Mostrar más'), findsNothing);
      await close(tester, db);
    });
  }

  testWidgets('a list that fits says nothing', (tester) async {
    final db = await open(tester, const TransactionsPage(), count: 2);
    expect(find.text('Gasto 1'), findsOneWidget);
    expect(find.text('Mostrar más'), findsNothing);
    await close(tester, db);
  });

  testWidgets('a search without results can go on with the older ones', (tester) async {
    final db = await open(tester, const TransactionsPage(), count: 3);
    await tester.enterText(find.byType(TextField), 'gasto 1');
    await _pump(tester);
    expect(find.text('Sin resultados'), findsOneWidget);
    expect(find.text('Se buscó en los 2 movimientos más recientes.'), findsOneWidget);

    await tap(tester, find.text('Buscar en los anteriores'));
    expect(find.text('Gasto 1'), findsOneWidget);
    expect(find.text('Sin resultados'), findsNothing);
    await close(tester, db);
  });

  testWidgets('the account detail does the same', (tester) async {
    final db = await open(tester, const AccountDetailPage(accountId: 'a'), count: 3);
    expect(find.text('Gasto 1'), findsNothing);
    await tap(tester, find.text('Mostrar más'));
    expect(find.text('Gasto 1'), findsOneWidget);
    expect(find.text('Mostrar más'), findsNothing);
    await close(tester, db);
  });
}
