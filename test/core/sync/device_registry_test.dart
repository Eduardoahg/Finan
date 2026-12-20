import 'package:finan_app/core/sync/device_registry.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStorage implements FlutterSecureStorage {
  final map = <String, String>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    switch (invocation.memberName) {
      case #read:
        return Future<String?>.value(map[key]);
      case #write:
        map[key] = invocation.namedArguments[#value] as String;
        return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test('DeviceRegistry remembers who adopted the legacy database', () async {
    final storage = _FakeStorage();
    final registry = DeviceRegistry(storage);

    expect(await registry.legacyAdoptedBy(), isNull);
    await registry.markLegacyAdopted('user-a');
    expect(await registry.legacyAdoptedBy(), 'user-a');
    expect(storage.map.keys, ['finan.legacy_adopted_by']);
    expect(await DeviceRegistry(storage).legacyAdoptedBy(), 'user-a');
  });

  test('DeviceRegistry remembers the deletions that failed', () async {
    final storage = _FakeStorage();
    final registry = DeviceRegistry(storage);
    expect(await registry.pendingDeletions(), isEmpty);

    // Concurrent changes do not overwrite each other.
    await Future.wait([registry.addPendingDeletion('a'), registry.addPendingDeletion('b')]);
    expect(await DeviceRegistry(storage).pendingDeletions(), {'a', 'b'});
    await registry.removePendingDeletion('a');
    expect(await DeviceRegistry(storage).pendingDeletions(), {'b'});

    expect(await registry.pendingDeletionIncludesLegacy('b'), isFalse);
    await registry.addPendingDeletion('b', includeLegacy: true);
    await registry.addPendingDeletion('b'); // does not take it back
    expect(await DeviceRegistry(storage).pendingDeletionIncludesLegacy('b'), isTrue);
    await registry.removePendingDeletion('b');
    expect(await registry.pendingDeletionIncludesLegacy('b'), isFalse);

    storage.map[DeviceRegistry.pendingDeletionsKey] = 'garbage';
    expect(await registry.pendingDeletions(), isEmpty);
  });
}
