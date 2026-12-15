import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'app_database.dart';
import 'local_database_store.dart';
import 'seed.dart';

LocalDatabaseStore createLocalDatabaseStore() => _NativeLocalDatabaseStore();

class _NativeLocalDatabaseStore implements LocalDatabaseStore {
  Future<File> _file(String name) async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}$name.sqlite');
  }

  @override
  Future<bool> hasData(String name) async {
    if (!(await _file(name)).existsSync()) return false;
    final db = AppDatabase.open(name: name, seeder: const Seeder.none());
    try {
      final row = await db.select(db.userSettings).get();
      return row.isNotEmpty;
    } finally {
      await db.close();
    }
  }

  @override
  Future<void> delete(String name) async {
    final file = await _file(name);
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final f = File('${file.path}$suffix');
      if (f.existsSync()) await f.delete();
    }
  }
}
