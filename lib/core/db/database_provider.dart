import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/providers.dart';
import '../sync/sync_engine.dart';
import '../utils/clock.dart';
import 'app_database.dart';
import 'seed.dart';

part 'database_provider.g.dart';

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

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final AppDatabase db;
  if (!ref.watch(cloudEnabledProvider)) {
    db = AppDatabase.open();
  } else {
    final userId = ref.watch(sessionUserIdProvider);
    if (userId == null) throw StateError('No session: no account database');
    db = ref.watch(databaseOpenerProvider)(accountDatabaseName(userId), Seeder(userId: userId));
    // Stamps of this account use the last measured server clock skew.
    unawaited(SyncEngine.restoreClockSkew(db, ref.read(clockSkewProvider)));
  }
  ref.onDispose(db.close);
  return db;
}
