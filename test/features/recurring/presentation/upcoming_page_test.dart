import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/recurring/domain/upcoming_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/recurring_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Runs a DB call while pumping the fake clock until it completes
  /// (Drift timers live in the test zone; `runAsync` would hang).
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

  Future<void> mountApp(WidgetTester tester, RecurringFixture f) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// One DOP account plus one 10.00 monthly rule starting on [startOn].
  Future<RecurringFixture> seed(
    WidgetTester tester, {
    required String startOn,
    required RecurringMode mode,
  }) async {
    final f = RecurringFixture(DateTime(2026, 12, 10, 8));
    final Account acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async => ok(await f.repo.save(f.draft(acc.id, startOn: startOn, mode: mode))),
    );
    await mountApp(tester, f);
    return f;
  }

  Future<void> openUpcoming(WidgetTester tester) async {
    await tester.tap(find.text('Próximos 7 días'));
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester, RecurringFixture f) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, f.close);
  }

  Set<UpcomingChart> selected(WidgetTester tester) => tester
      .widget<SegmentedButton<UpcomingChart>>(find.byType(SegmentedButton<UpcomingChart>))
      .selected;

  testWidgets('cambiar a Calendario persiste tras recrear la app', (tester) async {
    final f = await seed(tester, startOn: '2026-12-15', mode: RecurringMode.ask);
    await openUpcoming(tester);
    expect(selected(tester), {UpcomingChart.projection});

    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();
    expect(selected(tester), {UpcomingChart.calendar});

    final rows = await query(tester, () => f.db.select(f.db.appMeta).get());
    expect(rows.where((r) => r.key == 'upcoming.chart').single.value, 'calendar');

    // Recreate the whole app on the same database.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await mountApp(tester, f);
    await openUpcoming(tester);
    expect(selected(tester), {UpcomingChart.calendar});
    await dispose(tester, f);
  });

  testWidgets('Registrar en Por confirmar crea transaccion y quita el item', (tester) async {
    final f = await seed(tester, startOn: '2026-12-05', mode: RecurringMode.ask);
    await openUpcoming(tester);
    expect(find.text('Por confirmar'), findsWidgets);
    expect(find.text('Netflix'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Registrar'));
    await tester.pumpAndSettle();

    final txs = await query(tester, f.allTransactions);
    expect(txs, hasLength(1));
    expect(txs.single.origin, 'recurring');
    expect(find.widgetWithText(FilledButton, 'Registrar'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('Saltar quita el item sin crear transaccion', (tester) async {
    final f = await seed(tester, startOn: '2026-12-05', mode: RecurringMode.ask);
    await openUpcoming(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Saltar'));
    await tester.pumpAndSettle();

    expect(await query(tester, f.allTransactions), isEmpty);
    expect(find.widgetWithText(TextButton, 'Saltar'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('Editar con otro monto ofrece actualizar la regla con el cambio', (tester) async {
    final f = await seed(tester, startOn: '2026-12-05', mode: RecurringMode.ask);
    await openUpcoming(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Editar'));
    await tester.pumpAndSettle();
    final amount = find.widgetWithText(TextField, 'Monto');
    expect(tester.widget<TextField>(amount).controller!.text, '10.00');
    await tester.enterText(amount, '12');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect((await query(tester, f.allTransactions)).single.amountMinor, 1200);
    expect(find.textContaining('subió 20 %'), findsOneWidget);
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
    await tester.tap(find.text('Actualizar monto de la regla'));
    await tester.pumpAndSettle();
    final rule = (await query(tester, () => f.db.select(f.db.recurringRules).get())).single;
    expect(rule.amountMinor, 1200);
    await dispose(tester, f);
  });

  testWidgets('alerta de negativo visible en Inicio con texto (no solo color)', (tester) async {
    final f = await seed(tester, startOn: '2026-12-15', mode: RecurringMode.autoPost);
    expect(find.text('Próximos 7 días'), findsOneWidget);
    expect(find.text('Cuenta DOP quedaría en negativo el 15 dic 2026'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsWidgets);
    await dispose(tester, f);
  });

  testWidgets('modo privacidad oculta montos de la lista y suscripciones', (tester) async {
    final f = await seed(tester, startOn: '2026-12-15', mode: RecurringMode.autoPost);
    await openUpcoming(tester);
    await tester.scrollUntilVisible(find.text('Suscripciones'), 300);
    expect(find.textContaining('10.00'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ocultar montos'));
    await tester.pumpAndSettle();
    await openUpcoming(tester);
    await tester.scrollUntilVisible(find.text('Suscripciones'), 300);

    expect(find.textContaining('10.00'), findsNothing);
    expect(find.textContaining('••••'), findsWidgets);
    await dispose(tester, f);
  });

  testWidgets('solo la ocurrencia mas antigua de cada regla tiene acciones', (tester) async {
    final f = RecurringFixture(DateTime(2026, 12, 10, 8));
    final Account acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async => ok(
        await f.repo.save(
          f.draft(
            acc.id,
            startOn: '2026-11-26',
            frequency: RecurrenceFrequency.weekly,
            mode: RecurringMode.ask,
          ),
        ),
      ),
    );
    await mountApp(tester, f);
    await openUpcoming(tester);

    final post = find.widgetWithText(FilledButton, 'Registrar');
    expect(post, findsNWidgets(3));
    expect(tester.widget<FilledButton>(post.at(0)).onPressed, isNotNull);
    expect(tester.widget<FilledButton>(post.at(1)).onPressed, isNull);
    expect(tester.widget<FilledButton>(post.at(2)).onPressed, isNull);
    expect(find.text('Primero resuelve la ocurrencia anterior'), findsNWidgets(2));
    await dispose(tester, f);
  });

  testWidgets('calendario: cada celda tiene fecha y monto en el tooltip', (tester) async {
    final f = await seed(tester, startOn: '2026-12-15', mode: RecurringMode.autoPost);
    await openUpcoming(tester);
    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();

    bool cell(Widget w, String start) => w is Tooltip && (w.message ?? '').startsWith(start);
    final withAmount = find.byWidgetPredicate(
      (w) => cell(w, '15 dic 2026: ') && !cell(w, '15 dic 2026: sin'),
    );
    expect(withAmount, findsOneWidget);
    expect(find.byWidgetPredicate((w) => cell(w, '16 dic 2026: sin salidas')), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('>= 1024 dp: grafica a la izquierda y lista a la derecha', (tester) async {
    final f = await seed(tester, startOn: '2026-12-05', mode: RecurringMode.ask);
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próximos 7 días'));
    await tester.pumpAndSettle();

    final chart = tester.getTopLeft(find.byType(SegmentedButton<UpcomingChart>));
    final pending = tester.getTopLeft(find.widgetWithText(FilledButton, 'Registrar'));
    expect(chart.dx, lessThan(pending.dx));
    await dispose(tester, f);
  });

  testWidgets('Editar con monto menor muestra "bajó" con icono', (tester) async {
    final f = await seed(tester, startOn: '2026-12-05', mode: RecurringMode.ask);
    await openUpcoming(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('bajó 50 %'), findsOneWidget);
    expect(find.byIcon(Icons.trending_down), findsOneWidget);
    await dispose(tester, f);
  });
}
