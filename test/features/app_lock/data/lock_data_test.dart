import 'dart:convert';

import 'package:finan_app/features/app_lock/data/argon2_pin_hasher.dart';
import 'package:finan_app/features/app_lock/data/secure_lock_store.dart';
import 'package:finan_app/features/app_lock/domain/lock_record.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/supabase/memory_key_value_store.dart';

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
    late MemoryKeyValueStore memory;
    late SecureLockStore store;
    setUp(() => store = SecureLockStore(memory = MemoryKeyValueStore()));

    test('nothing stored is no lock', () async => expect(await store.read(), isA<NoLock>()));

    test('writes, reads and deletes without the PIN in clear', () async {
      final record = LockRecord(userId: 'u1', pin: await hasher.hash('135790'));
      expect(await store.write(record), isTrue);
      expect(memory.values.values, everyElement(isNot(contains('135790'))));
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

    test('a record the device lost is unreadable, not "no lock"', () async {
      final record = LockRecord(userId: 'u1', pin: await hasher.hash('135790'));
      await store.write(record);
      // The Android plugin deletes a value it cannot decrypt and answers null.
      memory.values.remove(SecureLockStore.key);
      expect(await store.read(), isA<UnreadableLock>());
      expect(await store.write(record), isTrue);
      expect(await store.read(), isA<SavedLock>());
      expect(await store.delete(), isTrue);
      expect(await store.read(), isA<NoLock>());
      expect(memory.values, isEmpty);
    });

    test('a PIN of an earlier version is protected from its first read', () async {
      final record = LockRecord(userId: 'u1', pin: await hasher.hash('135790'));
      memory.values[SecureLockStore.key] = record.encode();
      expect(await store.read(), isA<SavedLock>());
      memory.values.remove(SecureLockStore.key);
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
