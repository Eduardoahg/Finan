import 'dart:io';

import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/inbox/domain/pending_draft.dart';
import 'package:finan_app/features/inbox/domain/pending_item.dart';
import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/presentation/pending_item_tile.dart';
import 'package:finan_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _shop = 'TIENDA DE DEMOSTRACION';
const _category = 'Comida de la demostración › Antojos y meriendas';
const _categoryLine = 'Categoría sugerida: $_category';

PendingItem _item(int amountMinor) => PendingItem(
  id: 'p1',
  source: PendingSource.paste,
  draft: PendingDraft(
    kind: AlertKind.expense,
    amountMinor: amountMinor,
    currencyCode: 'DOP',
    occurredOn: '2026-12-01',
    dateFromAlert: true,
    description: _shop,
    confidenceBp: 9500,
    possibleDuplicate: false,
    categoryId: 'cat',
  ),
  status: PendingStatus.pending,
  createdAt: DateTime(2026, 12, 1),
  issues: const [],
);

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required double scale,
  required int amountMinor,
  String? destinationName,
  ({String label, VoidCallback onPressed})? walletAction,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(Insets.lg),
            children: [
              PendingItemTile(
                item: _item(amountMinor),
                accountName: 'Visa ••1111',
                categoryName: _category,
                onApprove: () {},
                onEdit: () {},
                onDiscard: () {},
                destinationName: destinationName,
                walletAction: walletAction,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// What a screen reader goes through, in order.
String _spoken(WidgetTester tester) => tester.semantics
    .simulatedAccessibilityTraversal()
    .map((node) => node.label)
    .where((label) => label.isNotEmpty)
    .join('\n');

void main() {
  // The default test font is far wider than the app's.
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final bytes = File('assets/fonts/Inter-$weight.ttf').readAsBytesSync();
      inter.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await inter.load();
  });

  for (final width in [320.0, 360.0]) {
    for (final scale in [1.0, 1.15, 1.3, 2.0]) {
      for (final amount in [125000, 12345678]) {
        testWidgets('fits $width dp at scale $scale with $amount', (tester) async {
          await _pump(tester, width: width, scale: scale, amountMinor: amount);

          expect(tester.takeException(), isNull);
          final line = find.text(_categoryLine);
          expect(tester.getSize(line).width, greaterThanOrEqualTo(200));
          expect(tester.getTopLeft(line).dx, tester.getTopLeft(find.text(_shop)).dx);
          if (scale <= 1.3) {
            expect(tester.getSize(find.byType(PendingItemTile)).height, lessThan(400));
          }
        });
      }
    }
  }

  testWidgets('a wide enough tile keeps the amount at the side', (tester) async {
    await _pump(tester, width: 360, scale: 1, amountMinor: 125000);

    final amount = tester.getRect(find.byType(AmountText));
    expect(amount.left, greaterThan(tester.getRect(find.text(_shop)).right - 1));
  });

  for (final width in [320.0, 600.0]) {
    testWidgets('reads title, details, category and amount at $width dp', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, width: width, scale: 1, amountMinor: 125000);

      final spoken = _spoken(tester);
      final order = [_shop, '01/12/2026', 'Categoría sugerida', '1,250.00'].map(spoken.indexOf);
      expect(order, everyElement(isNonNegative), reason: spoken);
      expect(order.toList(), order.toList()..sort(), reason: spoken);
      semantics.dispose();
    });
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('a withdrawal with its wallet button fits 320 dp at scale $scale', (tester) async {
      await _pump(
        tester,
        width: 320,
        scale: scale,
        amountMinor: 12345678,
        destinationName: 'Cartera/monedero',
        walletAction: (label: 'Crear Cartera/monedero', onPressed: () {}),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Entrará a Cartera/monedero'), findsOneWidget);
      expect(find.text('Crear Cartera/monedero'), findsOneWidget);
    });
  }
}
