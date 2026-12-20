import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/app_lock/domain/auto_lock_policy.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'fakes.dart';

class _Clock extends Clock {
  _Clock(this.time);
  DateTime time;
  @override
  DateTime now() => time;
}

void main() {
  late _Clock clock;
  late FakeLockStore store;
  late FakeHasher hasher;
  late FakeAuthRepository auth;
  late List<String> log;

  ProviderContainer start(StoredLock stored, {bool cloud = true, String? user = 'u1'}) {
    log = [];
    clock = _Clock(DateTime(2026, 12, 20, 12));
    store = FakeLockStore(stored, log);
    hasher = FakeHasher(log);
    auth = FakeAuthRepository(
      initial: user == null
          ? const AuthState.local()
          : AuthState.signedIn(email: 'ana@example.com', userId: user),
    );
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        cloudEnabledProvider.overrideWithValue(cloud),
        if (cloud) authRepositoryProvider.overrideWithValue(auth),
        if (cloud) authStateProvider.overrideWith((ref) => auth.watchState()),
        initialLockProvider.overrideWithValue(stored),
        lockStoreProvider.overrideWithValue(store),
        pinHasherProvider.overrideWithValue(hasher),
      ],
    );
    addTearDown(c.dispose);
    c.listen(isAppLockedProvider, (_, _) {});
    return c;
  }

  AppLock lock(ProviderContainer c) => c.read(appLockProvider.notifier);
  bool locked(ProviderContainer c) => c.read(isAppLockedProvider);

  test('without a lock the app is open', () => expect(locked(start(const NoLock())), isFalse));

  test('a saved lock starts locked and opens with its PIN', () async {
    final c = start(SavedLock(fakeRecord()));
    expect(locked(c), isTrue);
    expect(await lock(c).tryPin(badPin), PinAttempt.rejected);
    expect(locked(c), isTrue);
    expect(await lock(c).tryPin(goodPin), PinAttempt.accepted);
    expect(locked(c), isFalse);
    expect(store.record!.failures, 0);
  });

  test('the attempt is saved before the PIN is checked', () async {
    final c = start(SavedLock(fakeRecord()));
    await lock(c).tryPin(badPin);
    expect(log, ['write 1', 'verify']);
  });

  test('the fifth failure makes even the right PIN wait', () async {
    final c = start(SavedLock(fakeRecord(failures: 4)));
    expect(await lock(c).tryPin(badPin), PinAttempt.rejected);
    expect(lock(c).remainingWait(), const Duration(seconds: 30));
    expect(await lock(c).tryPin(goodPin), PinAttempt.waiting);
    expect(store.record!.failures, 5);

    clock.time = clock.time.add(const Duration(seconds: 30));
    expect(await lock(c).tryPin(goodPin), PinAttempt.accepted);
    expect(store.record!.failures, 0);
    expect(store.record!.blockedAtMs, isNull);
  });

  test('moving the clock back restarts the wait from the new time', () async {
    final now = DateTime(2026, 12, 20, 12).millisecondsSinceEpoch;
    final c = start(SavedLock(fakeRecord(failures: 5, blockedAtMs: now + 3600000)));
    expect(lock(c).remainingWait(), const Duration(seconds: 30));
    clock.time = clock.time.add(const Duration(seconds: 30));
    expect(lock(c).remainingWait(), Duration.zero);
  });

  test('a second PIN during a check is ignored', () async {
    final c = start(SavedLock(fakeRecord()));
    hasher.gate = Completer();
    final first = lock(c).tryPin(badPin);
    expect(await lock(c).tryPin(badPin), PinAttempt.busy);
    hasher.gate!.complete();
    expect(await first, PinAttempt.rejected);
    expect(store.record!.failures, 1);
  });

  test('does not check the PIN when the attempt cannot be saved', () async {
    final c = start(SavedLock(fakeRecord()));
    store.failing = true;
    expect(await lock(c).tryPin(goodPin), PinAttempt.failed);
    expect(log, ['write 1']);
    expect(locked(c), isTrue);
    expect(c.read(appLockProvider).checking, isFalse);

    store.failing = false;
    expect(await lock(c).tryPin(goodPin), PinAttempt.accepted);
  });

  test('biometrics open during a wait and reset the count, only when turned on', () async {
    final now = DateTime(2026, 12, 20, 12).millisecondsSinceEpoch;
    final record = fakeRecord(failures: 5, blockedAtMs: now);
    var c = start(SavedLock(record));
    await lock(c).unlockWithBiometrics();
    expect(locked(c), isTrue);

    c = start(SavedLock(record.copyWith(biometrics: true)));
    await lock(c).unlockWithBiometrics();
    expect(locked(c), isFalse);
    expect(store.record!.failures, 0);
  });

  test('confirmPin counts the failures but does not change the lock', () async {
    final c = start(const NoLock());
    await lock(c).setPin(goodPin);
    expect(await lock(c).confirmPin(badPin), PinAttempt.rejected);
    expect(store.record!.failures, 1);
    expect(await lock(c).confirmPin(goodPin), PinAttempt.accepted);
    expect(locked(c), isFalse);
  });

  group('setPin', () {
    test('turns the lock on for the account, unlocked', () async {
      final c = start(const NoLock());
      expect((await lock(c).setPin(goodPin)).isOk, isTrue);
      expect(store.record, fakeRecord());
      expect(locked(c), isFalse);
      lock(c).lock();
      expect(locked(c), isTrue);
    });

    test('refuses a weak PIN', () async {
      final c = start(const NoLock());
      expect(await lock(c).setPin('123456'), isA<Err<void>>());
      expect(store.record, isNull);
    });

    test('stays off when it cannot be saved', () async {
      final c = start(const NoLock());
      store.failing = true;
      expect((await lock(c).setPin(goodPin) as Err<void>).failure, isA<StorageFailure>());
      lock(c).lock();
      expect(locked(c), isFalse);
    });

    test('keeps the settings and clears the failures', () async {
      final c = start(
        SavedLock(
          fakeRecord(failures: 7, blockedAtMs: 1).copyWith(delay: AutoLockDelay.fiveMinutes),
        ),
      );
      await lock(c).setPin(badPin);
      expect(store.record!.pin, fakeHash(badPin));
      expect(store.record!.delay, AutoLockDelay.fiveMinutes);
      expect(store.record!.failures, 0);
      expect(locked(c), isFalse);
    });
  });

  test('settings are saved, and kept as they were when that fails', () async {
    final c = start(SavedLock(fakeRecord()));
    expect((await lock(c).update((r) => r.copyWith(hideOnBlur: false))).isOk, isTrue);
    expect(store.record!.hideOnBlur, isFalse);
    store.failing = true;
    expect((await lock(c).update((r) => r.copyWith(hideOnBlur: true))).isOk, isFalse);
    expect(c.read(appLockProvider).record!.hideOnBlur, isFalse);
  });

  test('turning it off deletes it, or says it could not', () async {
    final c = start(SavedLock(fakeRecord()));
    store.failing = true;
    expect((await lock(c).turnOff()).isOk, isFalse);
    expect(c.read(appLockProvider).enabled, isTrue);
    store.failing = false;
    expect((await lock(c).turnOff()).isOk, isTrue);
    expect(store.stored, isA<NoLock>());
    expect(locked(c), isFalse);
  });

  group('unreadable', () {
    test('stays locked and accepts no PIN', () async {
      final c = start(const UnreadableLock());
      expect(locked(c), isTrue);
      expect(await lock(c).tryPin(goodPin), PinAttempt.rejected);
      expect(locked(c), isTrue);
    });

    test('can be read again', () async {
      final c = start(const UnreadableLock());
      store.stored = SavedLock(fakeRecord());
      await lock(c).reload();
      expect(locked(c), isTrue);
      expect(await lock(c).tryPin(goodPin), PinAttempt.accepted);
    });

    test('a new PIN after recovery replaces it', () async {
      final c = start(const UnreadableLock());
      await lock(c).setPin(goodPin);
      expect(store.record, fakeRecord());
      expect(locked(c), isFalse);
    });
  });

  group('accounts', () {
    test('nobody signed in: not locked, and the lock is kept', () async {
      final c = start(SavedLock(fakeRecord()), user: null);
      expect(locked(c), isFalse);
      await pumpEventQueue();
      expect(store.record, isNotNull);
    });

    test('the session coming back by itself stays locked', () async {
      final c = start(SavedLock(fakeRecord()));
      auth.emit(const AuthState.local());
      await pumpEventQueue();
      expect(locked(c), isFalse);
      auth.emit(const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'));
      await pumpEventQueue();
      expect(locked(c), isTrue);
      lock(c).identityConfirmed();
      expect(locked(c), isFalse);
    });

    test('another account signing in deletes the lock', () async {
      final c = start(SavedLock(fakeRecord()), user: null);
      auth.emit(const AuthState.signedIn(email: 'eva@example.com', userId: 'u2'));
      await pumpEventQueue();
      expect(locked(c), isFalse);
      expect(store.stored, isA<NoLock>());
    });

    test('a lock of another account found at start is deleted', () async {
      final c = start(SavedLock(fakeRecord(userId: 'u9')));
      expect(locked(c), isFalse);
      await pumpEventQueue();
      expect(store.stored, isA<NoLock>());
    });

    test('an account deleted elsewhere takes its lock with it', () async {
      final c = start(SavedLock(fakeRecord()));
      await auth.signOutGoneAccount('u1');
      await pumpEventQueue();
      expect(c.read(appLockProvider).enabled, isFalse);
      expect(store.stored, isA<NoLock>());
    });

    test('works in a build without cloud', () async {
      final c = start(SavedLock(fakeRecord(userId: null)), cloud: false);
      expect(locked(c), isTrue);
    });
  });
}
