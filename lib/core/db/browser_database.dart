import 'package:drift/wasm.dart';

/// Where the site serves the two files the browser database needs.
final Uri sqlite3WasmUri = Uri.parse('sqlite3.wasm');
final Uri driftWorkerUri = Uri.parse('drift_worker.js');

/// Removes the emptied database [name] from the browser's file storage
/// (OPFS). Close it first. Resolves to whether nothing of it is left.
///
/// Only the lookups have a time limit: one that is given up deletes nothing.
/// A removal that started is always waited for, so it can never end later,
/// over a database the account opened again.
///
/// A database kept in IndexedDB stays there, empty: the browser holds its
/// removal back while another tab has it open, without limit, and every new
/// opening waits behind it.
Future<bool> removeBrowserDatabase(String name) async {
  Future<WasmProbeResult> probe() => WasmDatabase.probe(
    sqlite3Uri: sqlite3WasmUri,
    driftWorkerUri: driftWorkerUri,
    databaseName: name,
  ).timeout(const Duration(seconds: 10));
  final found = await probe();
  for (final database in found.existingDatabases) {
    if (database == (WebStorageApi.opfs, name)) await found.deleteDatabase(database);
  }
  return !(await probe()).existingDatabases.any((d) => d.$2 == name);
}
