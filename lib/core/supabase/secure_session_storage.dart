import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show LocalStorage;

import '../logging/app_logger.dart';

/// Minimal key/value boundary so the session storage can be tested without
/// the platform plugin.
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// [KeyValueStore] backed by `flutter_secure_storage` (Keychain, Keystore,
/// Windows credential store).
class FlutterSecureKeyValueStore implements KeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Keeps the Supabase session (tokens) in secure storage, never in plain
/// preferences. Not used on Web, where the browser storage is the documented
/// limitation (ARCHITECTURE §6).
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage(this._store);

  static const String sessionKey = 'finan.supabase.session';

  final KeyValueStore _store;

  @override
  Future<void> initialize() async {}

  /// Reads the stored session. An unreadable value (e.g. Keystore decrypt
  /// failure after a restore or device change) counts as absent and is
  /// deleted, so Supabase never fails to start because of it.
  Future<String?> _readSafely() async {
    try {
      return await _store.read(sessionKey);
    } on Object {
      AppLogger.warning('Stored session unreadable; discarding it');
      try {
        await _store.delete(sessionKey);
      } on Object {
        // Best effort only.
      }
      return null;
    }
  }

  @override
  Future<bool> hasAccessToken() async => (await _readSafely()) != null;

  @override
  Future<String?> accessToken() => _readSafely();

  @override
  Future<void> removePersistedSession() => _store.delete(sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _store.write(sessionKey, persistSessionString);
}
