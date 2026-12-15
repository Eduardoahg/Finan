import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/db/database_provider.dart';
import '../../core/logging/app_logger.dart';
import '../../core/sync/device_registry.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_remote.dart';
import '../../core/utils/clock.dart';
import '../auth/providers.dart';
import 'data/account_database_bootstrap.dart';
import 'data/supabase_sync_remote.dart';
import 'domain/setup_outcome.dart';

part 'providers.g.dart';

/// The server side of sync, bound to the signed-in account: its calls fail
/// with `SyncAuthException` as soon as the client's session belongs to
/// anyone else (or to nobody). Tests override it with a fake.
@Riverpod(keepAlive: true)
SyncRemote syncRemote(Ref ref) => SupabaseSyncRemote(
  Supabase.instance.client,
  // No session: bound to nobody, so every call fails as unauthenticated.
  userId: ref.watch(sessionUserIdProvider) ?? '',
);

/// Per-device marks kept outside the databases (who adopted `finan`).
@Riverpod(keepAlive: true)
DeviceRegistry deviceRegistry(Ref ref) => DeviceRegistry(const FlutterSecureStorage());

@Riverpod(keepAlive: true)
AccountDatabaseBootstrap accountDatabaseBootstrap(Ref ref) => AccountDatabaseBootstrap(
  store: ref.watch(localDatabaseStoreProvider),
  registry: ref.watch(deviceRegistryProvider),
  remote: ref.watch(syncRemoteProvider),
  open: ref.watch(databaseOpenerProvider),
  nowMs: () => ref.read(clockProvider).deviceUtcMs(),
  skew: ref.watch(clockSkewProvider),
);

/// Preparation of the local database of account [userId] (spec §5.2). Kept
/// alive by the account database and the router while that account is
/// signed in, and run again on the next sign-in, since the database may have
/// been deleted meanwhile. Never fails: errors are [SetupFailed].
///
/// Reads (not watches) the bootstrap: it is rebuilt when the session
/// changes, and that must not restart a setup that is under way; a setup for
/// an account that is no longer signed in is left to fail on the bound
/// remote.
@riverpod
Future<SetupOutcome> accountSetup(Ref ref, String userId) =>
    ref.read(accountDatabaseBootstrapProvider).prepare(userId);

/// Setup state of the signed-in account; `null` when cloud is off or nobody
/// is signed in.
@riverpod
AsyncValue<SetupOutcome>? currentAccountSetup(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final userId = ref.watch(sessionUserIdProvider);
  if (userId == null) return null;
  return ref.watch(accountSetupProvider(userId));
}

/// Sync engine of the signed-in account. `null` when cloud is off, nobody is
/// signed in, or the account database is not prepared yet.
@Riverpod(keepAlive: true)
SyncEngine? syncEngine(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final userId = ref.watch(sessionUserIdProvider);
  if (userId == null) return null;
  if (ref.watch(accountSetupProvider(userId)).value is! SetupReady) return null;
  final clock = ref.watch(clockProvider);
  return SyncEngine(
    db: ref.watch(appDatabaseProvider),
    remote: ref.watch(syncRemoteProvider),
    userId: userId,
    nowMs: clock.deviceUtcMs,
    // The app's shared instance: one skew and one high-water mark for the
    // engine and every repository stamp.
    skew: ref.watch(clockSkewProvider),
  );
}

/// Whether the first sync cycle of this session has finished (completed or
/// not). Generators that derive rows from synced data (recurring
/// occurrences) wait for it, so they see what other devices already
/// generated. Always `true` when cloud is off.
@Riverpod(keepAlive: true)
class FirstPullDone extends _$FirstPullDone {
  @override
  bool build() {
    if (!ref.watch(cloudEnabledProvider)) return true;
    final userId = ref.watch(sessionUserIdProvider);
    if (userId == null) return false;
    if (ref.watch(accountSetupProvider(userId)).value is! SetupReady) return false;
    Future<void>(_runFirstCycle);
    return false;
  }

  Future<void> _runFirstCycle() async {
    if (!ref.mounted) return;
    try {
      await ref.read(syncEngineProvider)?.syncOnce();
    } on Object catch (e, stack) {
      // Without an engine there is nothing to wait for; the generators run
      // on the local data and natural keys keep their rows unique.
      AppLogger.error('first sync of the session failed', e, stack);
    }
    if (ref.mounted) state = true;
  }
}
