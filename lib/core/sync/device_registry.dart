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
  Future<Set<String>> pendingDeletions() => _serial(_readPendingDeletions);

  Future<void> addPendingDeletion(String userId) => _serial(() async {
    final ids = await _readPendingDeletions();
    if (ids.add(userId)) await _writePendingDeletions(ids);
  });

  Future<void> removePendingDeletion(String userId) => _serial(() async {
    final ids = await _readPendingDeletions();
    if (ids.remove(userId)) await _writePendingDeletions(ids);
  });

  Future<Set<String>> _readPendingDeletions() async {
    final raw = await _storage.read(key: pendingDeletionsKey);
    if (raw == null) return {};
    try {
      return {...(jsonDecode(raw) as List<dynamic>).cast<String>()};
    } on Object {
      // Unreadable: delete nothing.
      return {};
    }
  }

  Future<void> _writePendingDeletions(Set<String> ids) =>
      _storage.write(key: pendingDeletionsKey, value: jsonEncode(ids.toList()));

  Future<void> _tail = Future<void>.value();

  /// One read-modify-write at a time.
  Future<T> _serial<T>(Future<T> Function() body) {
    final result = _tail.then((_) => body());
    _tail = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}
