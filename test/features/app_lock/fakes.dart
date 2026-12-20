import 'dart:async';

import 'package:finan_app/features/app_lock/domain/biometric_auth.dart';
import 'package:finan_app/features/app_lock/domain/lock_record.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/domain/pin_hasher.dart';

const goodPin = '135790';
const badPin = '246801';

PinHash fakeHash(String pin) =>
    PinHash(salt: 'c2FsdA==', hash: 'h$pin', memoryKib: 8, iterations: 1, lanes: 1);

LockRecord fakeRecord({String? userId = 'u1', int failures = 0, int? blockedAtMs}) => LockRecord(
  userId: userId,
  pin: fakeHash(goodPin),
  failures: failures,
  blockedAtMs: blockedAtMs,
);

class FakeHasher implements PinHasher {
  FakeHasher([this.log]);

  final List<String>? log;

  /// When set, `verify` waits for it.
  Completer<void>? gate;

  @override
  Future<PinHash> hash(String pin) async => fakeHash(pin);

  @override
  Future<bool> verify(String pin, PinHash expected) async {
    log?.add('verify');
    await gate?.future;
    return fakeHash(pin) == expected;
  }
}

class FakeLockStore implements LockStore {
  FakeLockStore([this.stored = const NoLock(), this.log]);

  StoredLock stored;
  final List<String>? log;
  bool failing = false;

  LockRecord? get record => switch (stored) {
    SavedLock(:final record) => record,
    _ => null,
  };

  @override
  Future<StoredLock> read() async => stored;

  @override
  Future<bool> write(LockRecord record) async {
    log?.add('write ${record.failures}');
    if (failing) return false;
    stored = SavedLock(record);
    return true;
  }

  @override
  Future<bool> delete() async {
    log?.add('delete');
    if (failing) return false;
    stored = const NoLock();
    return true;
  }
}

class FakeBiometrics implements BiometricAuth {
  bool isAvailable = false;
  bool accepts = false;
  int prompts = 0;

  /// When set, the system dialog stays open until it completes.
  Completer<void>? gate;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<bool> authenticate({
    required String title,
    required String reason,
    required String cancelLabel,
  }) async {
    prompts++;
    await gate?.future;
    return accepts;
  }
}
