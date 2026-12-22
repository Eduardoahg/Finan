import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/insights/domain/insight.dart';
import 'package:finan_app/features/insights/presentation/insights_card.dart';
import 'package:finan_app/features/insights/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<AppDatabase> pump(WidgetTester tester, List<Insight> insights) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          insightsProvider.overrideWith((ref) => Stream.value(insights)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(body: SingleChildScrollView(child: InsightsCard())),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    return db;
  }

  Future<void> close(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
  }

  testWidgets('shows each insight with its words and amount', (tester) async {
    final db = await pump(tester, const [
      LargeExpense(occurredOn: '2026-12-18', baseMinor: 500000, categoryId: null, timesTypical: 4),
      CategorySpike(categoryId: 'x', currentMinor: 200000, averageMinor: 100000, increaseBp: 10000),
      PossibleSubscription(counterpartyId: null, description: 'Música', typicalMinor: 30000, months: 3),
    ]);

    expect(find.text('El asistente notó'), findsOneWidget);
    expect(find.text('Gasto grande en Sin categoría'), findsOneWidget);
    expect(find.text('18 dic 2026 · unas 4 veces lo normal'), findsOneWidget);
    expect(find.text('Sin categoría subió 100 %'), findsOneWidget);
    expect(find.text('Música se cobra cada mes'), findsOneWidget);
    expect(find.textContaining('5,000.00'), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('hidden when there is nothing to say', (tester) async {
    final db = await pump(tester, const []);
    expect(find.byKey(const ValueKey('insights-card')), findsNothing);
    expect(find.text('El asistente notó'), findsNothing);
    await close(tester, db);
  });
}
