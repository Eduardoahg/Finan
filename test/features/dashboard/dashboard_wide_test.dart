import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/recurring/upcoming_providers.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/wide_harness.dart';

void main() {
  const summaries = [
    'Patrimonio neto',
    'Ingresos del mes',
    'Gastos del mes',
    'Por pagar en 7 días',
  ];

  Future<WideHarness> pump(
    WidgetTester tester,
    double width, {
    Set<HomeSection> hidden = const {},
    double height = 1400,
  }) async {
    final h = WideHarness(tester);
    final Account bank = await h.account('Banco');
    await h.movement(TransactionKind.income, bank, 543210, 'Nómina');
    await h.movement(TransactionKind.expense, bank, 12000, 'Farmacia');
    await h.mount(
      width,
      height: height,
      hidden: hidden,
      overrides: [
        upcomingWeekProvider.overrideWithValue(
          const UpcomingWeekSummary(
            outflowBaseMinor: 98765,
            baseCurrency: 'DOP',
            withoutRateCount: 0,
            pendingCount: 0,
          ),
        ),
      ],
    );
    return h;
  }

  Set<double> tops(WidgetTester tester) => {
    for (final label in summaries) tester.getTopLeft(find.text(label)).dy,
  };

  testWidgets('four summaries in a row from 1280, two before', (tester) async {
    final h = await pump(tester, 1440);
    expect(tops(tester), hasLength(1));
    h.resize(1100, 1400);
    await tester.pumpAndSettle();
    expect(tops(tester), hasLength(2));
    expect(tester.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('chart and table of the last movements', (tester) async {
    final h = await pump(tester, 1440);
    expect(find.byType(BarChart), findsOneWidget);
    for (final heading in ['Fecha', 'Descripción', 'Categoría / fuente', 'Cuenta', 'Monto']) {
      expect(find.text(heading), findsOneWidget);
    }
    await h.tap(find.text('Farmacia'));
    expect(find.text('Guardar cambios'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a hidden section takes its summary and its chart with it', (tester) async {
    final h = await pump(tester, 1440, hidden: {HomeSection.month, HomeSection.week});
    expect(find.text('Patrimonio neto'), findsOneWidget);
    expect(find.text('Ingresos del mes'), findsNothing);
    expect(find.text('Gastos del mes'), findsNothing);
    expect(find.text('Por pagar en 7 días'), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    await h.dispose();
  });

  testWidgets('everything of the wide column hidden leaves no gap', (tester) async {
    final h = await pump(
      tester,
      1440,
      hidden: {HomeSection.netWorth, HomeSection.month, HomeSection.week, HomeSection.recent},
    );
    for (final label in summaries) {
      expect(find.text(label), findsNothing);
    }
    expect(tester.getTopLeft(find.textContaining('Por tipo de cuenta')).dx, lessThan(300));
    await h.dispose();
  });

  testWidgets('hiding the amounts hides the new ones', (tester) async {
    final h = await pump(tester, 1440);
    expect(find.textContaining('5,432.10'), findsWidgets);
    expect(find.textContaining('987.65'), findsWidgets);
    await h.tap(h.nav('Ocultar montos'));
    expect(find.textContaining('5,432.10'), findsNothing);
    expect(find.textContaining('987.65'), findsNothing);
    expect(find.textContaining('120.00'), findsNothing);
    await h.dispose();
  });

  testWidgets('the search opens Movimientos with its box focused', (tester) async {
    final h = await pump(tester, 1440);
    await h.tap(find.text('Buscar movimientos'));
    expect(h.rail.selectedIndex, 1);
    final box = find.widgetWithText(
      TextField,
      'Buscar por descripción, cuenta, categoría o etiqueta',
    );
    expect(tester.widget<TextField>(box).focusNode!.hasPrimaryFocus, isTrue);
    await h.dispose();
  });

  testWidgets('the phone keeps its home', (tester) async {
    final h = await pump(tester, 400);
    expect(find.byType(BarChart), findsNothing);
    expect(find.text('Ingresos del mes'), findsNothing);
    expect(find.text('Buscar movimientos'), findsNothing);
    expect(find.text('Balance del mes'), findsOneWidget);
    await h.dispose();
  });
}
