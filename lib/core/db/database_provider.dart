import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/providers.dart';
import '../../features/sync/domain/setup_outcome.dart';
import '../../features/sync/providers.dart';
import '../utils/clock.dart';
import 'app_database.dart';
import 'local_database_store.dart';
import 'open_databases.dart';
import 'seed.dart';

part 'database_provider.g.dart';

/// Database of the app before accounts existed (and of cloud-off builds).
const String legacyDatabaseName = 'finan';

/// Name of the local database of account [userId].
String accountDatabaseName(String userId) => 'finan_$userId';

/// User id of the signed-in account; `null` when signed out or cloud is off.
@Riverpod(keepAlive: true)
String? sessionUserId(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final state = ref.watch(authStateProvider).value;
  return state is AuthSignedIn ? state.userId : null;
}

/// Opens a named database. Tests override it with in-memory databases.
typedef DatabaseOpener = AppDatabase Function(String name, Seeder seeder);

@Riverpod(keepAlive: true)
DatabaseOpener databaseOpener(Ref ref) =>
    (name, seeder) => AppDatabase.open(name: name, seeder: seeder);

/// Inspects and deletes account databases on this device.
@Riverpod(keepAlive: true)
LocalDatabaseStore localDatabaseStore(Ref ref) => LocalDatabaseStore();

/// Account databases currently open, so they can be closed before deletion.
@Riverpod(keepAlive: true)
OpenDatabases openDatabases(Ref ref) => OpenDatabases();

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) {
    final db = AppDatabase.open();
    ref.onDispose(db.close);
    return db;
  }
  final userId = ref.watch(sessionUserIdProvider);
  if (userId == null) throw StateError('No session: no account database');
  // Only a prepared database is opened, and never seeded here: the setup
  // seeded it if it is a new account; a downloaded or adopted one must not
  // get default categories on top of its own (spec §5.2).
  if (ref.watch(accountSetupProvider(userId)).value is! SetupReady) {
    throw StateError('Account database not prepared yet');
  }
  final name = accountDatabaseName(userId);
  final db = ref.watch(databaseOpenerProvider)(name, const Seeder.none());
  // The open restores the saved skew and stamp high-water mark before any
  // statement runs, so the first stamp of the session cannot go backwards.
  db.clockState = ref.read(clockSkewProvider);
  final open = ref.read(openDatabasesProvider)..opened(name, db);
  ref.onDispose(() => open.close(name, db));
  return db;
}
