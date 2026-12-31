import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_harness.dart';

void main() {
  const five = ['Inicio', 'Movimientos', 'Cuentas', 'Reportes', 'Más'];

  testWidgets('seven sections, in order', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1440);
    const all = ['Inicio', 'Movimientos', 'Cuentas', 'Reportes', 'Préstamos', 'Metas', 'Más'];
    expect(h.rail.destinations, hasLength(all.length));
    final tops = [for (final label in all) tester.getTopLeft(h.nav(label)).dy];
    expect(tops, [...tops]..sort());
    await h.dispose();
  });

  testWidgets('loans and goals open with one click and without a back arrow', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1440);
    for (final (label, index) in const [('Préstamos', 4), ('Metas', 5)]) {
      await h.tap(h.nav(label));
      expect(h.rail.selectedIndex, index);
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    }
    await h.tap(h.nav('Más'));
    expect(h.rail.selectedIndex, 6);
    expect(find.text('Otras opciones'), findsOneWidget);
    await h.tap(h.nav('Inicio'));
    expect(h.rail.selectedIndex, 0);
    await h.dispose();
  });

  testWidgets('what stays inside Más marks Más and keeps its back arrow', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1440);
    await h.tap(h.nav('Más'));
    await h.tap(find.text('Otras opciones'));
    await h.tap(find.text('Categorías'));
    expect(h.rail.selectedIndex, 6);
    expect(find.byType(BackButton), findsOneWidget);
    await h.tap(find.byType(BackButton));
    await h.tap(find.text('Préstamos').last);
    expect(find.widgetWithText(AppBar, 'Préstamos'), findsOneWidget);
    expect(h.rail.selectedIndex, 4);
    await h.dispose();
  });

  testWidgets('the number of pending items is in view', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1440, pending: 3);
    expect(h.nav('3'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('in a low window the sections scroll and the bottom stays', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1100, height: 420);
    expect(tester.getRect(h.nav('Ocultar montos')).bottom, lessThanOrEqualTo(420));
    await tester.ensureVisible(h.nav('Más'));
    await tester.pumpAndSettle();
    await h.tap(h.nav('Más'));
    expect(h.rail.selectedIndex, 6);
    await h.tap(h.nav('Ocultar montos'));
    expect(h.nav('Mostrar montos'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('narrower windows keep their five sections', (tester) async {
    final h = WideHarness(tester);
    await h.mount(800);
    expect(h.rail.destinations, hasLength(five.length));
    expect(h.nav('Préstamos'), findsNothing);
    h.resize(400);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(five.length));
    await h.dispose();
  });

  testWidgets('narrowing the window stays on the same screen', (tester) async {
    final h = WideHarness(tester);
    await h.mount(1440);
    await h.tap(h.nav('Préstamos'));
    h.resize(800);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Préstamos'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(h.rail.selectedIndex, 4);
    await h.dispose();
  });
}
