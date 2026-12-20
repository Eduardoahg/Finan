import 'package:finan_app/core/supabase/secure_session_storage.dart';

/// [KeyValueStore] in memory; [broken] makes every call throw.
class MemoryKeyValueStore implements KeyValueStore {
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
