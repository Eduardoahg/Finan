import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';
import 'lock_ui_harness.dart';

final _home = find.byType(DashboardPage);

void main() {
  lockTest('never shows the content before the PIN', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()), settle: false);
    expect(_home, findsNothing);
    expect(lockScreen, findsOneWidget);
    await tester.pumpAndSettle();
    expect(_home, findsNothing);

    await h.type(badPin);
    expect(find.textContaining('Te quedan 4 intentos'), findsOneWidget);
    await h.type(goodPin);
    expect(lockScreen, findsNothing);
    expect(_home, findsOneWidget);
  });

  lockTest('without a lock nothing changes', (tester, h) async {
    await h.mount(const NoLock());
    expect(_home, findsOneWidget);
    await h.leave(const Duration(hours: 1));
    expect(lockScreen, findsNothing);
  });

  lockTest('counts down the wait and then accepts the PIN', (tester, h) async {
    await h.mount(SavedLock(fakeRecord(failures: 4)));
    await h.type(badPin);
    expect(find.textContaining('0:30'), findsOneWidget);
    await h.type(goodPin);
    expect(lockScreen, findsOneWidget);
    h.clock.time = h.clock.time.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    await h.type(goodPin);
    expect(lockScreen, findsNothing);
  });

  lockTest('locks after a minute away, not before, and keeps a half-filled form', (
    tester,
    h,
  ) async {
    await h.mount(SavedLock(fakeRecord()));
    await h.type(goodPin);
    await h.go(Routes.newIncomeSource);
    await tester.enterText(find.byType(TextField).first, 'Alquiler de Juan');

    await h.leave(const Duration(seconds: 59));
    expect(lockScreen, findsNothing);
    await h.leave(const Duration(seconds: 60));
    expect(lockScreen, findsOneWidget);
    expect(find.text('Alquiler de Juan'), findsNothing);

    await h.type(goodPin);
    expect(find.text('Alquiler de Juan'), findsOneWidget);
  });

  lockTest('covers dialogs and messages', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()));
    await h.type(goodPin);
    showDialog<void>(
      context: tester.element(_home),
      builder: (_) => const AlertDialog(title: Text('Diálogo')),
    ).ignore();
    await tester.pumpAndSettle();
    expect(find.text('Diálogo'), findsOneWidget);

    h.container.read(appLockProvider.notifier).lock();
    await tester.pump();
    showRootMessage('Mensaje');
    await tester.pumpAndSettle();
    expect(find.text('Diálogo'), findsNothing);
    expect(find.text('Mensaje'), findsNothing);

    await h.type(goodPin);
    expect(find.text('Diálogo'), findsOneWidget);
  });

  lockTest('Android back does not move the page underneath', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()));
    await h.type(goodPin);
    await h.go(Routes.categories);
    h.container.read(appLockProvider.notifier).lock();
    await tester.pumpAndSettle();
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      calls.add(call.method);
      return null;
    });
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, contains('SystemNavigator.pop'));
    expect(h.location, Routes.categories);
    expect(lockScreen, findsOneWidget);
  });

  lockTest('a screen reader finds every key on its own', (tester, h) async {
    final semantics = tester.ensureSemantics();
    await h.mount(SavedLock(fakeRecord().copyWith(biometrics: true)));
    for (final label in ['PIN, 0 de 6 dígitos', 'Usar huella o rostro', 'Borrar', '7']) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    semantics.dispose();
  });

  lockTest('accepts the keyboard digits and backspace', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()));
    Future<void> key(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pump();
    }

    await key(LogicalKeyboardKey.digit9);
    await key(LogicalKeyboardKey.backspace);
    for (final k in [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.numpad3,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit9,
      LogicalKeyboardKey.digit0,
    ]) {
      await key(k);
    }
    await tester.pumpAndSettle();
    expect(lockScreen, findsNothing);
  });

  lockTest('shows the welcome page when the session ends while locked', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()));
    h.auth.emit(const AuthState.local());
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(lockScreen, findsNothing);
  });

  group('biometrics', () {
    lockTest('asks once and opens', (tester, h) async {
      h.biometrics
        ..isAvailable = true
        ..accepts = true;
      await h.mount(SavedLock(fakeRecord().copyWith(biometrics: true)));
      expect(h.biometrics.prompts, 1);
      expect(_home, findsOneWidget);
    });

    lockTest('cancelled leaves the PIN and a button to ask again', (tester, h) async {
      h.biometrics.isAvailable = true;
      await h.mount(SavedLock(fakeRecord().copyWith(biometrics: true)));
      expect(h.biometrics.prompts, 1);
      expect(lockScreen, findsOneWidget);
      h.biometrics.accepts = true;
      await tester.tap(find.byKey(const ValueKey('pin-biometrics')));
      await tester.pumpAndSettle();
      expect(_home, findsOneWidget);
    });

    lockTest('turned off: never asks', (tester, h) async {
      h.biometrics.isAvailable = true;
      await h.mount(SavedLock(fakeRecord()));
      expect(h.biometrics.prompts, 0);
      expect(find.byKey(const ValueKey('pin-biometrics')), findsNothing);
    });
  });

  group('Windows', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);

    lockTest('covers the app while another window is in front', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.type(goodPin);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_home, findsNothing);
      expect(lockScreen, findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(_home, findsOneWidget);
    }, variant: windows);

    lockTest('uncovered when turned off, but still locks by time', (tester, h) async {
      await h.mount(SavedLock(fakeRecord().copyWith(hideOnBlur: false)));
      await h.type(goodPin);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_home, findsOneWidget);
      h.clock.time = h.clock.time.add(const Duration(minutes: 1));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(lockScreen, findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }, variant: windows);

    lockTest('a mouse move after the computer slept locks', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.type(goodPin);
      // Asleep: time passes and no timer runs.
      h.clock.time = h.clock.time.add(const Duration(hours: 1));
      await tester.tapAt(const Offset(250, 5));
      await tester.pumpAndSettle();
      expect(lockScreen, findsOneWidget);
    }, variant: windows);

    lockTest('locks after five minutes without use', (tester, h) async {
      await h.mount(SavedLock(fakeRecord()));
      await h.type(goodPin);
      Future<void> pass(Duration d) async {
        h.clock.time = h.clock.time.add(d);
        await tester.pump(d);
        await tester.pump();
      }

      await pass(const Duration(minutes: 4));
      await tester.tapAt(const Offset(250, 5));
      await pass(const Duration(minutes: 4));
      expect(lockScreen, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await pass(const Duration(minutes: 4));
      expect(lockScreen, findsNothing);
      await pass(const Duration(minutes: 1));
      expect(lockScreen, findsOneWidget);
    }, variant: windows);
  });

  lockTest('Android does not lock or cover while in front', (tester, h) async {
    await h.mount(SavedLock(fakeRecord()));
    await h.type(goodPin);
    h.clock.time = h.clock.time.add(const Duration(minutes: 10));
    await tester.pump(const Duration(minutes: 10));
    expect(_home, findsOneWidget);
    // The notification shade: the app is still visible.
    await h.leave(const Duration(minutes: 10), to: AppLifecycleState.inactive);
    expect(_home, findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
