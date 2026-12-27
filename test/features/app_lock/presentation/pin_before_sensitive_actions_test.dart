import 'package:finan_app/app/router.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/presentation/confirm_pin_page.dart';
import 'package:finan_app/features/auth/presentation/delete_account_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';
import 'lock_ui_harness.dart';

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// Signed in, with the lock already opened.
  Future<void> open(LockUiHarness h, StoredLock stored, String location) async {
    await h.mount(stored);
    if (stored is SavedLock) await h.type(goodPin);
    await h.go(location);
  }

  final pinPage = find.byType(ConfirmPinPage);

  lockTest('deleting the account asks for the PIN first', (tester, h) async {
    await open(h, SavedLock(fakeRecord()), Routes.userAccount);
    await tap(tester, 'Eliminar mi cuenta');
    expect(pinPage, findsOneWidget);
    expect(find.byType(DeleteAccountDialog), findsNothing);

    await h.type(badPin);
    expect(find.byType(DeleteAccountDialog), findsNothing);
    await h.type(goodPin);
    expect(pinPage, findsNothing);
    expect(find.byType(DeleteAccountDialog), findsOneWidget);
  });

  for (final (option, next) in [
    ('Respaldo cifrado', 'Guardar respaldo'),
    ('Respaldo sin cifrar (JSON)', 'Guardar sin cifrar'),
  ]) {
    lockTest('"$option" asks for the PIN first', (tester, h) async {
      await open(h, SavedLock(fakeRecord()), Routes.backup);
      await tap(tester, option);
      expect(pinPage, findsOneWidget);
      expect(find.text(next), findsNothing);

      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
      expect(find.text(next), findsNothing);

      await tap(tester, option);
      await h.type(goodPin);
      expect(find.text(next), findsOneWidget);
    });
  }

  lockTest('the CSV asks for the PIN first', (tester, h) async {
    await open(h, SavedLock(fakeRecord()), Routes.backup);
    await tap(tester, 'Movimientos (CSV)');
    expect(pinPage, findsOneWidget);
  });

  lockTest('without a PIN nothing extra is asked', (tester, h) async {
    await open(h, const NoLock(), Routes.userAccount);
    await tap(tester, 'Eliminar mi cuenta');
    expect(pinPage, findsNothing);
    expect(find.byType(DeleteAccountDialog), findsOneWidget);
  });
}
