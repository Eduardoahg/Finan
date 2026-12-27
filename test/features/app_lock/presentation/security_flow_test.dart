import 'dart:async';

import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/app_lock/domain/auto_lock_policy.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';
import 'lock_ui_harness.dart';

const _otherPin = '908172';

void main() {
  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  final pinSwitch = find.byKey(const ValueKey('security-pin'));
  final biometricSwitch = find.byKey(const ValueKey('security-biometrics'));

  group('forgotten PIN', () {
    Future<void> sendCode(WidgetTester tester) async {
      await tap(tester, find.byKey(const ValueKey('lock-forgot')));
      await tap(tester, find.text('Enviar código'));
    }

    Future<void> enterCode(WidgetTester tester) async {
      await tester.enterText(find.byKey(const ValueKey('forgot-pin-code')), '123456');
      await tap(tester, find.byKey(const ValueKey('forgot-pin-confirm')));
    }

    lockTest('the code of the email allows a new PIN', (tester, h) async {
      await h.mount(SavedLock(fakeRecord(failures: 9)));
      await tap(tester, find.byKey(const ValueKey('lock-forgot')));
      expect(find.textContaining('a•••@example.com'), findsOneWidget);
      expect(find.textContaining('ana@example.com'), findsNothing);
      await tap(tester, find.text('Enviar código'));
      expect(h.auth.identityRequests, 1);
      await enterCode(tester);
      await h.type(_otherPin);
      await h.type(_otherPin);
      expect(lockScreen, findsNothing);
      expect(h.store.record!.pin, fakeHash(_otherPin));
      expect(h.store.record!.failures, 0);
    });

    lockTest('a wrong code and no connection keep it locked', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      h.auth.identityRequestResult = const Err(NetworkFailure());
      await sendCode(tester);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      h.auth.identityRequestResult = const Ok(null);
      await tap(tester, find.text('Enviar código'));
      h.auth.identityResult = const Err(AuthFailure('El código no es válido o venció'));
      await enterCode(tester);
      expect(find.text('El código no es válido o venció'), findsOneWidget);
      expect(h.store.record, fakeRecord());
    });

    lockTest('is the way out of an unreadable lock', (tester, h) async {
      await h.mount(const UnreadableLock());
      expect(find.byKey(const ValueKey('pin-1')), findsNothing);
      await sendCode(tester);
      await enterCode(tester);
      await h.type(_otherPin);
      await h.type(_otherPin);
      expect(lockScreen, findsNothing);
    });

    lockTest('is not offered without cloud', (tester, h) async {
      await h.mount(SavedLock(fakeRecord(userId: null)), cloud: false);
      expect(lockScreen, findsOneWidget);
      expect(find.byKey(const ValueKey('lock-forgot')), findsNothing);
    });
  });

  group('security page', () {
    Future<void> open(WidgetTester tester, LockUiHarness h, StoredLock stored) async {
      await h.mount(stored);
      if (stored is SavedLock) await h.type(goodPin);
      await tap(tester, find.text('Más'));
      await tap(tester, find.text('Configuración'));
      await tap(tester, find.text('Seguridad'));
    }

    lockTest('turns the lock on with the PIN written twice', (tester, h) async {
      await open(tester, h, const NoLock());
      expect(find.text('Cambiar PIN'), findsNothing);
      await tap(tester, pinSwitch);
      await h.type('123456');
      expect(find.textContaining('muy fácil'), findsOneWidget);
      await h.type(goodPin);
      await h.type(badPin);
      expect(find.textContaining('no coinciden'), findsOneWidget);
      expect(h.store.record, isNull);
      await h.type(goodPin);
      await h.type(goodPin);
      expect(h.store.record!.pin, fakeHash(goodPin));
      expect(find.text('Cambiar PIN'), findsOneWidget);
    });

    lockTest('turning it off asks for the PIN', (tester, h) async {
      await open(tester, h, SavedLock(fakeRecord()));
      await tap(tester, pinSwitch);
      await h.type(badPin);
      expect(h.store.record, isNotNull);
      await h.type(goodPin);
      expect(h.store.stored, isA<NoLock>());
      expect(find.text('Cambiar PIN'), findsNothing);
    });

    lockTest('changes the PIN after the current one', (tester, h) async {
      await open(tester, h, SavedLock(fakeRecord()));
      await tap(tester, find.text('Cambiar PIN'));
      await h.type(goodPin);
      await h.type(_otherPin);
      await h.type(_otherPin);
      expect(h.store.record!.pin, fakeHash(_otherPin));
    });

    lockTest('changes the time', (tester, h) async {
      await open(tester, h, SavedLock(fakeRecord()));
      expect(find.text('Después de 1 minuto'), findsOneWidget);
      await tap(tester, find.text('Bloquear al salir'));
      await tap(tester, find.text('Después de 15 minutos'));
      expect(h.store.record!.delay, AutoLockDelay.fifteenMinutes);
    });

    lockTest('biometrics need the device, the PIN and one good try', (tester, h) async {
      await open(tester, h, SavedLock(fakeRecord()));
      expect(biometricSwitch, findsNothing);
      await h.go(Routes.settings);
      h.biometrics.isAvailable = true;
      await tap(tester, find.text('Seguridad'));
      await tap(tester, biometricSwitch);
      await h.type(goodPin);
      expect(h.biometrics.prompts, 1);
      expect(h.store.record!.biometrics, isFalse);
      h.biometrics.accepts = true;
      await tap(tester, biometricSwitch);
      await h.type(goodPin);
      expect(h.store.record!.biometrics, isTrue);
      await tap(tester, biometricSwitch);
      expect(h.store.record!.biometrics, isFalse);
    });

    lockTest('leaving with the fingerprint dialog open still locks', (tester, h) async {
      h.biometrics.isAvailable = true;
      await open(tester, h, SavedLock(fakeRecord()));
      h.biometrics.gate = Completer();
      await tap(tester, biometricSwitch);
      await h.type(goodPin);
      expect(h.biometrics.prompts, 1);
      await h.leave(const Duration(hours: 1));
      expect(lockScreen, findsOneWidget);
      h.biometrics.gate!.complete();
      await tester.pumpAndSettle();
      expect(lockScreen, findsOneWidget);
    });

    lockTest('warns that without cloud there is no recovery', (tester, h) async {
      await h.mount(const NoLock(), cloud: false);
      await tap(tester, find.text('Más'));
      await tap(tester, find.text('Configuración'));
      await tap(tester, find.text('Seguridad'));
      expect(find.textContaining('no podrás recuperarlo'), findsOneWidget);
    });
  });

  group('account', () {
    lockTest('signing out deletes the PIN', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.type(goodPin);
      await h.go(Routes.userAccount);
      await tap(tester, find.text('Cerrar sesión'));
      await tap(tester, find.text('Cerrar sesión').last);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(h.store.stored, isA<NoLock>());
    });

    lockTest('deleting the account deletes the PIN', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.type(goodPin);
      await h.go(Routes.userAccount);
      await tap(tester, find.text('Eliminar mi cuenta'));
      await h.type(goodPin);
      await tester.enterText(find.byKey(const ValueKey('delete-account-field')), 'ELIMINAR');
      await tester.pump();
      await tap(tester, find.byKey(const ValueKey('delete-account-confirm')));
      expect(h.store.stored, isA<NoLock>());
    });

    lockTest('signing in again with a code opens the app', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.auth.signOut();
      await tester.pumpAndSettle();
      expect(h.store.record, isNotNull);
      await tap(tester, find.byKey(const ValueKey('welcome-sign-in')));
      await tester.enterText(find.byType(TextField).first, 'ana@example.com');
      await tap(tester, find.byType(FilledButton).first);
      await tester.enterText(find.byKey(const ValueKey('sign-in-code-field')), '123456');
      await tap(tester, find.byType(FilledButton).first);
      expect(lockScreen, findsNothing);
      expect(h.location, Routes.home);
    });
  });
}
