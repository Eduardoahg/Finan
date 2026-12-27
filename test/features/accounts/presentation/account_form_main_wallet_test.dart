import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/presentation/account_form_page.dart';
import 'package:finan_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late GoRouter router;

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

  Future<String> addCash(WidgetTester tester, String name, {String currency = 'DOP'}) async {
    final r = await query(
      tester,
      () => DriftAccountRepository(db, const Clock(), IdGenerator()).save(
        Account(
          id: '',
          name: name,
          type: AccountType.cash,
          currencyCode: currency,
          openingBalanceMinor: 0,
          openingDate: DateTime(2026, 1),
        ),
      ),
    );
    return (r as Ok<Account>).value.id;
  }

  Future<List<String>> main(WidgetTester tester) => query(tester, () async {
    final rows = await db.select(db.accounts).get();
    return [
      for (final r in rows)
        if (DriftAccountRepository.mapAccountRow(r).isMainWallet) r.id,
    ];
  });

  Future<void> pumpForms(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('inicio')),
        ),
        GoRoute(
          path: '/edit/:id',
          builder: (_, state) => AccountFormPage(accountId: state.pathParameters['id']),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String id) async {
    router.push('/edit/$id').ignore();
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.text('inicio'), findsOneWidget);
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, db.close);
  }

  final toggle = find.widgetWithText(SwitchListTile, 'Cartera principal');

  setUp(() => db = AppDatabase(NativeDatabase.memory()));

  testWidgets('a single wallet of its currency has nothing to choose', (tester) async {
    final cash = await addCash(tester, 'Cartera');
    await addCash(tester, 'Dólares', currency: 'USD');
    await pumpForms(tester);
    await open(tester, cash);
    expect(find.text('Guardar cambios'), findsOneWidget);
    expect(toggle, findsNothing);
    await dispose(tester);
  });

  testWidgets('marks, keeps and unmarks the main wallet', (tester) async {
    final box = await addCash(tester, 'Caja');
    final wallet = await addCash(tester, 'Cartera');
    await pumpForms(tester);

    await open(tester, wallet);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await save(tester);
    expect(await main(tester), [wallet]);

    // Saving another wallet does not take the choice away.
    await open(tester, box);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await save(tester);
    expect(await main(tester), [wallet]);

    await open(tester, wallet);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await save(tester);
    expect(await main(tester), isEmpty);
    await dispose(tester);
  });
}
