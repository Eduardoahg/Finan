import 'package:finan_app/core/supabase/secure_session_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingStore extends _FakeStore {
  bool deleted = false;

  @override
  Future<String?> read(String key) async => throw StateError('decrypt failed');

  @override
  Future<void> delete(String key) async {
    deleted = true;
    throw StateError('delete failed');
  }
}

class _FakeStore implements KeyValueStore {
  final map = <String, String>{};

  @override
  Future<String?> read(String key) async => map[key];

  @override
  Future<void> write(String key, String value) async => map[key] = value;

  @override
  Future<void> delete(String key) async => map.remove(key);
}

void main() {
  test('storage persists, reads and removes the session', () async {
    final store = _FakeStore();
    final storage = SecureSessionStorage(store);

    await storage.initialize();
    expect(await storage.hasAccessToken(), isFalse);
    expect(await storage.accessToken(), isNull);

    await storage.persistSession('{"session":1}');
    expect(store.map.keys, ['finan.supabase.session']);
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), '{"session":1}');

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
    expect(store.map, isEmpty);
  });

  test('an unreadable stored session reads as absent and is cleaned up', () async {
    final store = _ThrowingStore();
    final storage = SecureSessionStorage(store);

    expect(await storage.hasAccessToken(), isFalse);
    expect(await storage.accessToken(), isNull);
    expect(store.deleted, isTrue);
  });
}
