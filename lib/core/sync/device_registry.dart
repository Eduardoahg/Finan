import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers, per device, which account adopted the pre-account ("legacy")
/// local database, so a second account never inherits it.
class DeviceRegistry {
  DeviceRegistry(this._storage);

  static const String legacyKey = 'finan.legacy_adopted_by';

  final FlutterSecureStorage _storage;

  Future<String?> legacyAdoptedBy() => _storage.read(key: legacyKey);

  Future<void> markLegacyAdopted(String userId) => _storage.write(key: legacyKey, value: userId);
}
