import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/inbox/domain/pending_draft.dart';
import 'package:finan_app/features/inbox/domain/pending_item.dart';
import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/presentation/pending_item_tile.dart';
import 'package:finan_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _item = PendingItem(
  id: 'p1',
  source: PendingSource.paste,
  draft: const PendingDraft(
    kind: AlertKind.expense,
    amountMinor: 12345678,
    currencyCode: 'DOP',
    occurredOn: '2026-12-01',
    dateFromAlert: true,
    description: 'TIENDA DE DEMOSTRACION',
    confidenceBp: 9500,
    possibleDuplicate: false,
    categoryId: 'cat',
  ),
  status: PendingStatus.pending,
  createdAt: DateTime(2026, 12, 1),
  issues: const [],
);

void main() {
  testWidgets('the suggested category fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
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
                  item: _item,
                  accountName: 'Visa ••1111',
                  categoryName: 'Comida de la demostración › Antojos y meriendas',
                  onApprove: () {},
                  onEdit: () {},
                  onDiscard: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Categoría sugerida'), findsOneWidget);
    expect(find.byType(AmountText), findsOneWidget);
  });
}
