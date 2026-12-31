import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/presentation/account_detail_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Every tab stays alive and shows the same message, so a form that closes with
// one must animate only with the tab on screen.
void main() {
  for (final size in const [Size(500, 1800), Size(800, 1800), Size(1300, 1800)]) {
    testWidgets('the message after saving an account animates once at $size', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      Future<void> settleDb() async {
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      DriftAccountRepository(db, const Clock(), IdGenerator())
          .save(
            Account(
              id: '',
              name: 'Banco Demo',
              type: AccountType.checking,
              currencyCode: 'DOP',
              openingBalanceMinor: 0,
              openingDate: DateTime(2026, 1),
            ),
          )
          .ignore();
      await settleDb();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const FinanApp(),
        ),
      );
      await tester.pumpAndSettle();
      // Visit every tab: only the visited ones stay alive.
      for (final tab in ['Movimientos', 'Reportes', 'Más', 'Cuentas']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Banco Demo').first);
      await tester.pumpAndSettle();

      // Twice: the second form opens over the message of the first.
      for (var i = 0; i < 2; i++) {
        await tester.tap(
          find
              .descendant(
                of: find.byType(AccountDetailPage),
                matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Editar').last);
        await tester.pumpAndSettle();
        // On a wide window the form has its own, lower one.
        await tester.ensureVisible(find.text('Guardar cambios'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar cambios'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Cuenta actualizada'), findsWidgets);
      }

      await tester.pumpWidget(const SizedBox());
      db.close().ignore();
      await settleDb();
    });
  }
}
