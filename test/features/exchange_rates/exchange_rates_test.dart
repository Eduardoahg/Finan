import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/exchange_rates/data/drift_exchange_rate_repository.dart';
import 'package:finan_app/features/exchange_rates/presentation/exchange_rates_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../loans/data/loan_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('latest rate', () {
    late LoanFixture f;
    late DriftExchangeRateRepository rates;

    setUp(() {
      f = LoanFixture(DateTime(2026, 12, 10, 8));
      rates = DriftExchangeRateRepository(f.db, f.clock, IdGenerator());
    });
    tearDown(() => f.close());

    Future<void> expectLatest(int rateE8) async {
      expect(await f.txs.latestRate('USD', 'DOP'), rateE8);
      expect(await rates.watchLatestToBase('DOP').first, {'USD': rateE8});
    }

    test('a future rate does not replace the one in force', () async {
      await f.addRate('2026-12-01', 6000000000);
      await f.addRate('2026-12-10', 6100000000);
      await f.addRate('2026-12-11', 7000000000);
      await expectLatest(6100000000);
    });

    test('the future rate counts from its day on', () async {
      await f.addRate('2026-12-01', 6000000000);
      await f.addRate('2026-12-11', 7000000000);
      f.clock.current = DateTime(2026, 12, 11);
      await expectLatest(7000000000);
    });

    test('with only future rates, the nearest one is better than none', () async {
      await f.addRate('2027-01-01', 8000000000);
      await f.addRate('2026-12-11', 7000000000);
      await expectLatest(7000000000);
    });
  });

  testWidgets('deleting a rate asks first', (tester) async {
    final f = LoanFixture(DateTime(2026, 12, 10, 8));
    await f.addRate('2026-12-01', 6000000000);
    Future<void> pump() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(f.db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const ExchangeRatesPage(),
        ),
      ),
    );
    await pump();
    final rate = find.descendant(of: find.byType(ListTile), matching: find.textContaining('1 USD'));
    expect(rate, findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar'));
    await pump();
    expect(find.text('¿Eliminar esta tasa?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await pump();
    expect(rate, findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar'));
    await pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await pump();
    expect(rate, findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await f.close();
  });
}
