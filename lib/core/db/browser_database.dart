import 'package:drift/wasm.dart';

/// Where the site serves the two files the browser database needs.
final Uri sqlite3WasmUri = Uri.parse('sqlite3.wasm');
final Uri driftWorkerUri = Uri.parse('drift_worker.js');

/// Removes database [name] from the browser, wherever it is stored (OPFS or
/// IndexedDB). Close it first. Resolves to whether it is gone: another tab
/// that still has it open can prevent it.
Future<bool> removeBrowserDatabase(String name) async {
  Future<WasmProbeResult> probe() => WasmDatabase.probe(
    sqlite3Uri: sqlite3WasmUri,
    driftWorkerUri: driftWorkerUri,
    databaseName: name,
  );
  final found = await probe();
  for (final database in found.existingDatabases.where((d) => d.$2 == name)) {
    await found.deleteDatabase(database);
  }
  return !(await probe()).existingDatabases.any((d) => d.$2 == name);
}
