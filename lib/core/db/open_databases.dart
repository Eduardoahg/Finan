import 'app_database.dart';

/// Account databases the app has open, by name, so a database can be closed
/// (and the close awaited) before its files are deleted: on Windows a file
/// still held open cannot be deleted.
class OpenDatabases {
  final _open = <String, AppDatabase>{};
  final _closing = <AppDatabase, Future<void>>{};
  final _lastClose = <String, Future<void>>{};

  /// [db] was opened under [name].
  void opened(String name, AppDatabase db) => _open[name] = db;

  /// Closes [db] once; later calls get the same future.
  Future<void> close(String name, AppDatabase db) {
    if (identical(_open[name], db)) _open.remove(name);
    final closing = _closing[db] ??= db.close();
    _lastClose[name] = closing;
    return closing;
  }

  /// Closes the database open under [name], or waits for the close already
  /// under way. Completes at once when it was never opened.
  Future<void> closeNamed(String name) {
    final db = _open[name];
    if (db != null) return close(name, db);
    return _lastClose[name] ?? Future<void>.value();
  }
}
