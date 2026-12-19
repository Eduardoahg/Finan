import 'package:finan_app/core/db/local_database_store.dart';

/// Records which databases were deleted; nothing is on disk.
class FakeLocalDatabaseStore implements LocalDatabaseStore {
  final deleted = <String>[];

  /// Makes [delete] fail while set.
  Object? deleteError;

  /// How long [delete] takes.
  Duration deleteDelay = Duration.zero;

  @override
  Future<bool> hasData(String name) async => false;

  @override
  Future<void> delete(String name) async {
    if (deleteDelay > Duration.zero) await Future<void>.delayed(deleteDelay);
    if (deleteError != null) throw deleteError!;
    deleted.add(name);
  }
}
