import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Per-device marks kept outside the databases: which account adopted the
/// pre-account ("legacy") local database, so a second account never inherits
/// it, and the account databases whose deletion failed and must be retried.
class DeviceRegistry {
  DeviceRegistry(this._storage);

  static const String legacyKey = 'finan.legacy_adopted_by';

  final FlutterSecureStorage _storage;

  Future<String?> legacyAdoptedBy() => _storage.read(key: legacyKey);

  Future<void> markLegacyAdopted(String userId) => _storage.write(key: legacyKey, value: userId);

  static const String pendingDeletionsKey = 'finan.pending_deletions';

  /// Accounts whose local database still has to be deleted.
  Future<Set<String>> pendingDeletions() =>
      _serial(() async => (await _readPendingDeletions()).keys.toSet());

  /// Whether the remembered deletion of [userId] includes the pre-account
  /// database it adopted. False when none is remembered.
  Future<bool> pendingDeletionIncludesLegacy(String userId) =>
      _serial(() async => (await _readPendingDeletions())[userId] ?? false);

  /// Once remembered with [includeLegacy] it stays so until removed.
  Future<void> addPendingDeletion(String userId, {bool includeLegacy = false}) => _serial(() async {
    final pending = await _readPendingDeletions();
    final value = includeLegacy || (pending[userId] ?? false);
    if (pending[userId] == value) return;
    pending[userId] = value;
    await _writePendingDeletions(pending);
  });

  Future<void> removePendingDeletion(String userId) => _serial(() async {
    final pending = await _readPendingDeletions();
    if (pending.remove(userId) != null) await _writePendingDeletions(pending);
  });

  /// Account id to whether its deletion includes the pre-account database.
  Future<Map<String, bool>> _readPendingDeletions() async {
    final raw = await _storage.read(key: pendingDeletionsKey);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as bool));
    } on Object {
      // Unreadable: delete nothing.
      return {};
    }
  }

  Future<void> _writePendingDeletions(Map<String, bool> pending) =>
      _storage.write(key: pendingDeletionsKey, value: jsonEncode(pending));

  Future<void> _tail = Future<void>.value();

  /// One read-modify-write at a time.
  Future<T> _serial<T>(Future<T> Function() body) {
    final result = _tail.then((_) => body());
    _tail = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}
