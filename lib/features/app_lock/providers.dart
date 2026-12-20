import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result/result.dart';
import '../../core/supabase/secure_session_storage.dart';
import '../../core/utils/clock.dart';
import '../auth/domain/auth_state.dart';
import '../auth/providers.dart';
import 'data/argon2_pin_hasher.dart';
import 'data/local_biometric_auth.dart';
import 'data/secure_lock_store.dart';
import 'domain/app_lock_state.dart';
import 'domain/attempt_policy.dart';
import 'domain/biometric_auth.dart';
import 'domain/lock_record.dart';
import 'domain/lock_store.dart';
import 'domain/pin_hasher.dart';
import 'domain/pin_policy.dart';

export 'domain/app_lock_state.dart';

part 'providers.g.dart';

/// Lock found when the app started. Overridden in `bootstrap`, so the first
/// frame already knows whether to ask for the PIN.
@Riverpod(keepAlive: true)
StoredLock initialLock(Ref ref) => const NoLock();

@Riverpod(keepAlive: true)
LockStore lockStore(Ref ref) => SecureLockStore(FlutterSecureKeyValueStore());

@Riverpod(keepAlive: true)
PinHasher pinHasher(Ref ref) => const Argon2PinHasher();

@Riverpod(keepAlive: true)
BiometricAuth biometricAuth(Ref ref) => LocalBiometricAuth();

/// Read again each time the security page opens: the user may have enrolled a
/// fingerprint meanwhile.
@riverpod
Future<bool> biometricsAvailable(Ref ref) => ref.watch(biometricAuthProvider).available();

/// Signed-in account, read synchronously: `authStateProvider` has no value
/// yet in the first frame, and the app must not show through it.
@Riverpod(keepAlive: true)
String? lockAccountId(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  ref.watch(authStateProvider);
  final state = ref.watch(authRepositoryProvider).current;
  return state is AuthSignedIn ? state.userId : null;
}

/// Whether the app must be covered now. With cloud and nobody signed in the
/// welcome page is the gate, so the lock waits for its account to come back.
@Riverpod(keepAlive: true)
bool isAppLocked(Ref ref) {
  final lock = ref.watch(appLockProvider);
  final account = ref.watch(lockAccountIdProvider);
  if (!lock.locked) return false;
  if (ref.watch(cloudEnabledProvider) && account == null) return false;
  return lock.unreadable || lock.record?.userId == account;
}

/// Owns the lock of this device: the stored record and whether it is closed.
@Riverpod(keepAlive: true)
class AppLock extends _$AppLock {
  /// Store operations run one after another, in call order.
  Future<void> _io = Future.value();

  /// The system asks for the fingerprint: that is not leaving the app.
  bool biometricPromptOpen = false;

  @override
  AppLockState build() {
    ref.listen(lockAccountIdProvider, (_, account) {
      if (_isForeign(state.record, account)) unawaited(clear());
    });
    if (ref.watch(cloudEnabledProvider)) {
      final gone = ref.watch(authRepositoryProvider).watchAccountGone().listen((userId) {
        if (state.record?.userId == userId) unawaited(clear());
      });
      ref.onDispose(gone.cancel);
    }
    switch (ref.watch(initialLockProvider)) {
      case NoLock():
        return const AppLockState();
      case UnreadableLock():
        return const AppLockState(unreadable: true, locked: true);
      case SavedLock(:final record):
        if (_isForeign(record, ref.read(lockAccountIdProvider))) {
          unawaited(_serial(_store.delete));
          return const AppLockState();
        }
        return AppLockState(record: record, locked: true);
    }
  }

  LockStore get _store => ref.read(lockStoreProvider);
  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  /// The lock of one account never applies to another.
  static bool _isForeign(LockRecord? record, String? account) =>
      record != null && account != null && record.userId != account;

  Future<bool> _serial(Future<bool> Function() op) {
    final result = _io.then((_) => op());
    _io = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  void lock() {
    if (state.enabled && !state.locked) state = state.copyWith(locked: true);
  }

  /// Opens the app because the owner of the account was just confirmed.
  void identityConfirmed() => state = state.copyWith(locked: false);

  /// What is left of the wait after too many failures.
  Duration remainingWait() {
    final record = state.record;
    final since = record?.blockedAtMs;
    if (record == null || since == null) return Duration.zero;
    final now = _now;
    if (now < since) {
      // The clock went back: the wait starts again from the new time.
      final next = record.copyWith(blockedAtMs: now);
      state = state.copyWith(record: next);
      unawaited(_serial(() => _store.write(next)));
    }
    return AttemptPolicy.remaining(
      failures: record.failures,
      blockedAtMs: now < since ? now : since,
      nowMs: now,
    );
  }

  /// Checks [pin] and opens the app if it is right.
  Future<PinAttempt> tryPin(String pin) async {
    final attempt = await confirmPin(pin);
    if (attempt == PinAttempt.accepted) state = state.copyWith(locked: false);
    return attempt;
  }

  /// Checks [pin] before a change of the security settings. Failures count
  /// as on the lock screen.
  Future<PinAttempt> confirmPin(String pin) async {
    if (state.checking) return PinAttempt.busy;
    final record = state.record;
    if (record == null) return PinAttempt.rejected;
    if (remainingWait() > Duration.zero) return PinAttempt.waiting;

    // Saved first, so closing the app during the check forgives nothing. If
    // it cannot be saved the PIN is not checked: a full disk must not give
    // free attempts.
    final failures = record.failures + 1;
    final counted = record.copyWith(
      failures: failures,
      blockedAtMs: AttemptPolicy.waitAfter(failures) > Duration.zero ? _now : null,
    );
    state = state.copyWith(checking: true);
    var accepted = false;
    try {
      if (!await _serial(() => _store.write(counted))) return PinAttempt.failed;
      // The session may have ended while saving.
      if (state.record?.pin != counted.pin) return PinAttempt.rejected;
      state = state.copyWith(record: counted);
      accepted = await ref.read(pinHasherProvider).verify(pin, counted.pin);
    } finally {
      state = state.copyWith(checking: false);
    }
    // Turned off or replaced meanwhile (the session ended): nothing to open.
    if (state.record?.pin != counted.pin) return PinAttempt.rejected;
    if (accepted) await _forgiveFailures();
    return accepted ? PinAttempt.accepted : PinAttempt.rejected;
  }

  Future<void> _forgiveFailures() async {
    final record = state.record;
    if (record == null) return;
    final clean = record.copyWith(failures: 0, blockedAtMs: null);
    state = state.copyWith(record: clean);
    await _serial(() => _store.write(clean));
  }

  /// The device accepted the fingerprint or face.
  Future<void> unlockWithBiometrics() async {
    if (!(state.record?.biometrics ?? false)) return;
    state = state.copyWith(locked: false);
    await _forgiveFailures();
  }

  /// Sets the first PIN or replaces it, keeping the other settings.
  Future<Result<void>> setPin(String pin) async {
    if (PinPolicy.check(pin) != null) return const Err(ValidationFailure({'pin': 'PIN no válido'}));
    final account = ref.read(lockAccountIdProvider);
    final hash = await ref.read(pinHasherProvider).hash(pin);
    final record =
        state.record?.copyWith(pin: hash, failures: 0, blockedAtMs: null) ??
        LockRecord(userId: account, pin: hash);
    if (!await _serial(() => _store.write(record))) return const Err(StorageFailure());
    if (ref.read(lockAccountIdProvider) != account) {
      // The session changed meanwhile: this PIN belongs to nobody here.
      await clear();
      return const Err(StorageFailure());
    }
    state = AppLockState(record: record);
    return const Ok(null);
  }

  Future<Result<void>> update(LockRecord Function(LockRecord record) change) async {
    final record = state.record;
    if (record == null) return const Err(StorageFailure());
    final next = change(record);
    if (!await _serial(() => _store.write(next))) return const Err(StorageFailure());
    state = state.copyWith(record: next);
    return const Ok(null);
  }

  Future<Result<void>> turnOff() async {
    if (!await _serial(_store.delete)) return const Err(StorageFailure());
    state = const AppLockState();
    return const Ok(null);
  }

  /// The account left this device: its lock goes with it. If the deletion
  /// fails, the leftover is deleted when another account signs in.
  Future<void> clear() async {
    state = const AppLockState();
    await _serial(_store.delete);
  }

  /// Reads the stored lock again, when it could not be read.
  Future<void> reload() async {
    if (!state.unreadable) return;
    if (await _store.read() case SavedLock(:final record)) {
      state = AppLockState(record: record, locked: true);
    }
  }
}
