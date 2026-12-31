import 'package:finan_app/app/router.dart';
import 'package:finan_app/features/accounts/presentation/account_form_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_harness.dart';

void main() {
  final form = find.byType(AccountFormPage);
  final name = find.widgetWithText(TextField, 'Nombre');

  Future<WideHarness> openForm(WidgetTester tester, double width) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.mount(width);
    await h.tap(find.text('Cuentas').last);
    await h.tap(find.text('Nueva cuenta'));
    expect(form, findsOneWidget);
    return h;
  }

  testWidgets('a centered window with the screen behind', (tester) async {
    final h = await openForm(tester, 1440);
    final area = tester.getRect(form);
    expect(area.width, lessThanOrEqualTo(672));
    expect(area.center.dx, 720);
    expect(area.top, greaterThan(0));
    expect(find.text('Banco'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a click outside keeps it; Esc and its button close it', (tester) async {
    final h = await openForm(tester, 1440);
    await tester.tapAt(const Offset(20, 450));
    await tester.pumpAndSettle();
    expect(form, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(form, findsNothing);

    await h.tap(find.text('Nueva cuenta'));
    await h.tap(find.byType(CloseButton));
    expect(form, findsNothing);
    await h.dispose();
  });

  testWidgets('Esc in a dialog of the form closes only the dialog', (tester) async {
    final h = await openForm(tester, 1440);
    showDialog<void>(
      context: tester.element(form),
      builder: (_) => const AlertDialog(title: Text('Encima')),
    ).ignore();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Encima'), findsNothing);
    expect(form, findsOneWidget);
    await h.dispose();
  });

  testWidgets('resizing the window keeps what was typed', (tester) async {
    final h = await openForm(tester, 1440);
    await tester.enterText(name, 'Caja chica');
    h.resize(800);
    await tester.pumpAndSettle();
    expect(find.text('Caja chica'), findsOneWidget);
    expect(tester.getSize(form).width, 800);
    h.resize(1440);
    await tester.pumpAndSettle();
    expect(find.text('Caja chica'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('saving closes it and says so', (tester) async {
    final h = await openForm(tester, 1440);
    await tester.enterText(name, 'Caja chica');
    // The field scrolls into view when typed in: let it finish.
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await h.tap(find.text('Crear cuenta'));
    expect(tester.takeException(), isNull);
    expect(form, findsNothing);
    expect(find.text('Cuenta creada'), findsWidgets);
    expect(find.text('Caja chica'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('its messages show in it, and the older ones do not cover it', (tester) async {
    final h = await openForm(tester, 1440);
    Finder inForm(String text) => find.descendant(of: form, matching: find.text(text));
    ScaffoldMessengerState messenger() => ScaffoldMessenger.of(
      tester.element(find.descendant(of: form, matching: find.byType(ListView))),
    );

    messenger().showSnackBar(const SnackBar(content: Text('Falta algo')));
    await tester.pumpAndSettle();
    expect(find.text('Falta algo'), findsOneWidget);
    expect(inForm('Falta algo'), findsOneWidget);

    final closed = messenger();
    await h.tap(find.byType(CloseButton));
    // As the forms do: they close and then say what they did.
    closed.showSnackBar(const SnackBar(content: Text('Listo')));
    await tester.pumpAndSettle();
    expect(find.text('Listo'), findsWidgets);

    await h.tap(find.text('Nueva cuenta'));
    expect(inForm('Listo'), findsNothing);
    await h.dispose();
  });

  testWidgets('a direct link opens it over its screen', (tester) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.mount(1440);
    ProviderScope.containerOf(tester.element(find.byType(NavigationRail)))
        .read(routerProvider)
        .go(Routes.newAccount);
    await tester.pumpAndSettle();
    expect(form, findsOneWidget);
    expect(find.text('Elige una cuenta para ver su detalle'), findsOneWidget);
    expect(h.rail.selectedIndex, 2);
    await h.tap(find.byType(CloseButton));
    expect(form, findsNothing);
    await h.dispose();
  });

  testWidgets('a movement over another section does not change the marked one', (tester) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.mount(1440);
    await h.tap(h.nav('Metas'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(CloseButton), findsOneWidget);
    expect(h.rail.selectedIndex, 5);
    await h.dispose();
  });

  testWidgets('on a phone it fills the screen', (tester) async {
    final h = await openForm(tester, 400);
    expect(tester.getSize(form), const Size(400, 900));
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
    await h.dispose();
  });
}
