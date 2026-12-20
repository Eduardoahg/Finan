import 'dart:convert';

import 'package:finan_app/core/supabase/secure_session_storage.dart';
import 'package:finan_app/features/app_lock/data/argon2_pin_hasher.dart';
import 'package:finan_app/features/app_lock/data/secure_lock_store.dart';
import 'package:finan_app/features/app_lock/domain/lock_record.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements KeyValueStore {
  final values = <String, String>{};
  bool broken = false;

  void _check() {
    if (broken) throw StateError('keystore');
  }

  @override
  Future<String?> read(String key) async {
    _check();
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _check();
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _check();
    values.remove(key);
  }
}

void main() {
  // Small cost: the real one is measured on devices.
  const hasher = Argon2PinHasher(memoryKib: 64, iterations: 1);

  test('verifies the right PIN only', () async {
    final hash = await hasher.hash('135790');
    expect(await hasher.verify('135790', hash), isTrue);
    expect(await hasher.verify('135791', hash), isFalse);
  });

  test('salts every hash', () async {
    final a = await hasher.hash('135790');
    final b = await hasher.hash('135790');
    expect(a.salt, isNot(b.salt));
    expect(a.hash, isNot(b.hash));
    expect(base64Decode(a.salt), hasLength(16));
    expect(base64Decode(a.hash), hasLength(32));
  });

  test('verifies with the cost stored in the hash, not the current one', () async {
    final hash = await hasher.hash('135790');
    const newer = Argon2PinHasher(memoryKib: 128, iterations: 2);
    expect(await newer.verify('135790', hash), isTrue);
  });

  group('SecureLockStore', () {
    late _MemoryStore memory;
    late SecureLockStore store;
    setUp(() => store = SecureLockStore(memory = _MemoryStore()));

    test('nothing stored is no lock', () async => expect(await store.read(), isA<NoLock>()));

    test('writes, reads and deletes without the PIN in clear', () async {
      final record = LockRecord(userId: 'u1', pin: await hasher.hash('135790'));
      expect(await store.write(record), isTrue);
      expect(memory.values.values.single, isNot(contains('135790')));
      expect((await store.read() as SavedLock).record, record);
      expect(await store.delete(), isTrue);
      expect(await store.read(), isA<NoLock>());
    });

    test('garbage or a failing keystore is unreadable, never "no lock"', () async {
      memory.values[SecureLockStore.key] = '{broken';
      expect(await store.read(), isA<UnreadableLock>());
      memory.broken = true;
      expect(await store.read(), isA<UnreadableLock>());
    });

    test('reports a failed write or delete', () async {
      memory.broken = true;
      final record = LockRecord(userId: 'u1', pin: await hasher.hash('135790'));
      expect(await store.write(record), isFalse);
      expect(await store.delete(), isFalse);
    });
  });
}
