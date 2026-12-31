import 'package:finan_app/features/accounts/presentation/account_detail_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/wide_harness.dart';

void main() {
  const invitation = 'Elige una cuenta para ver su detalle';

  testWidgets('the chosen account shows beside the list', (tester) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.account('Ahorro');
    await h.mount(1440);
    await h.tap(h.nav('Cuentas'));
    expect(find.text(invitation), findsOneWidget);
    // Loans and goals are already in the sidebar.
    expect(find.text('Préstamos'), findsOneWidget);

    await h.tap(find.text('Banco'));
    expect(find.text(invitation), findsNothing);
    expect(find.text('Ajustar saldo'), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    final tile = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Banco'));
    expect(tile.selected, isTrue);
    await h.dispose();
  });

  testWidgets('deleting it brings the invitation back', (tester) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.account('Ahorro');
    await h.mount(1440);
    await h.tap(h.nav('Cuentas'));
    await h.tap(find.text('Banco'));
    await h.tap(
      find
          .descendant(
            of: find.byType(AccountDetailPage),
            matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
          )
          .first,
    );
    await h.tap(find.text('Eliminar').last);
    await h.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    expect(find.text(invitation), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    expect(find.text('Banco'), findsNothing);
    await h.dispose();
  });

  testWidgets('on a phone it opens its own page', (tester) async {
    final h = WideHarness(tester);
    await h.account('Banco');
    await h.mount(400);
    await h.tap(find.text('Cuentas').last);
    expect(find.text(invitation), findsNothing);
    expect(find.text('Préstamos'), findsOneWidget);
    await h.tap(find.text('Banco'));
    expect(find.text('Ajustar saldo'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    await h.dispose();
  });
}
