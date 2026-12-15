import 'package:finan_app/core/db/local_database_store.dart';

/// Records which databases were deleted; nothing is on disk.
class FakeLocalDatabaseStore implements LocalDatabaseStore {
  final deleted = <String>[];

  @override
  Future<bool> hasData(String name) async => false;

  @override
  Future<void> delete(String name) async => deleted.add(name);
}
