import 'package:finan_app/core/supabase/secure_session_storage.dart';
import 'package:finan_app/features/tutorial/data/tutorial_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements KeyValueStore {
  final values = <String, String>{};
  bool broken = false;

  @override
  Future<String?> read(String key) async => broken ? throw StateError('broken') : values[key];

  @override
  Future<void> write(String key, String value) async =>
      broken ? throw StateError('broken') : values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  test('is seen only once marked', () async {
    final store = SecureTutorialStore(_Store());
    expect(await store.seen(), isFalse);
    await store.markSeen();
    expect(await store.seen(), isTrue);
  });

  test('an unreadable mark never makes it show on every start', () async {
    final store = SecureTutorialStore(_Store()..broken = true);
    expect(await store.seen(), isTrue);
    await store.markSeen();
  });
}
