import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/db/database_provider.dart';
import '../../core/logging/app_logger.dart';
import '../../core/sync/device_registry.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_remote.dart';
import '../../core/sync/sync_tables.dart';
import '../../core/utils/clock.dart';
import '../auth/domain/auth_state.dart';
import '../auth/providers.dart';
import 'data/account_data_eraser.dart';
import 'data/account_database_bootstrap.dart';
import 'data/supabase_sync_remote.dart';
import 'domain/setup_outcome.dart';
import 'domain/sync_status.dart';
import 'presentation/sync_scheduler.dart';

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
  openDatabases: ref.watch(openDatabasesProvider),
  eraser: ref.watch(accountDataEraserProvider),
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

/// Whether the app is in the foreground. Set by `SyncRunner` from the app
/// lifecycle; sync never runs in the background.
@Riverpod(keepAlive: true)
class AppForeground extends _$AppForeground {
  @override
  bool build() => true;

  void set(bool foreground) => state = foreground;
}

/// Scheduler of the signed-in account's sync cycles (spec §5.3.6). `null`
/// when there is no engine. Rebuilt for each account: the previous one is
/// disposed, which stops its timers and drops a cycle still in flight.
@Riverpod(keepAlive: true)
SyncScheduler? syncScheduler(Ref ref) {
  final engine = ref.watch(syncEngineProvider);
  final userId = ref.watch(sessionUserIdProvider);
  if (engine == null || userId == null) return null;
  final db = ref.watch(appDatabaseProvider);
  // Read now: the report of a deleted account arrives after this provider
  // was disposed with the session.
  final auth = ref.read(authRepositoryProvider);
  final scheduler = SyncScheduler(
    sync: engine.syncOnce,
    pendingRows: engine.pendingSnapshot,
    localChanges: db.tableUpdates().where(
      (updates) => updates.any((u) => _syncedTables.contains(u.table)),
    ),
    foreground: ref.read(appForegroundProvider),
    // `listen` below only delivers later changes.
    online: ref.read(onlineProvider).value ?? true,
    onReport: (report) {
      if (report.accountGone) unawaited(auth.signOutGoneAccount(userId));
    },
  );
  ref
    ..listen(appForegroundProvider, (_, foreground) {
      foreground ? scheduler.resume() : scheduler.pause();
    })
    ..listen(onlineProvider, (_, online) {
      final value = online.value;
      if (value != null) scheduler.connectivityChanged(value);
    })
    ..onDispose(scheduler.dispose);
  scheduler.start();
  return scheduler;
}

final Set<String> _syncedTables = syncTableOrder.toSet();

/// Whether the first sync cycle of this session has finished (completed or
/// not). Generators that derive rows from synced data (recurring
/// occurrences) wait for it, so they see what other devices already
/// generated. Always `true` when cloud is off.
@Riverpod(keepAlive: true)
class FirstPullDone extends _$FirstPullDone {
  @override
  bool build() {
    if (!ref.watch(cloudEnabledProvider)) return true;
    final scheduler = ref.watch(syncSchedulerProvider);
    if (scheduler == null) return false;
    unawaited(
      scheduler.firstCycleDone.then((_) {
        // A newer session may have replaced this scheduler meanwhile.
        if (ref.mounted && identical(ref.read(syncSchedulerProvider), scheduler)) state = true;
      }),
    );
    return false;
  }
}

/// Sync state for Más > Cuenta; [SyncStatus] with no data when there is no
/// engine. Recomputed when the database changes or a cycle starts or ends.
@riverpod
Stream<SyncStatus> syncStatus(Ref ref) {
  final engine = ref.watch(syncEngineProvider);
  final scheduler = ref.watch(syncSchedulerProvider);
  if (engine == null) return Stream.value(const SyncStatus());
  final db = ref.watch(appDatabaseProvider);
  final out = StreamController<SyncStatus>();
  var computing = false;
  var again = false;

  Future<void> compute() async {
    if (computing) {
      again = true;
      return;
    }
    computing = true;
    try {
      do {
        again = false;
        final pending = await engine.pendingCount();
        final rejected = await engine.rejectedCount();
        final last = await engine.lastSuccessMs();
        if (out.isClosed) return;
        out.add(
          SyncStatus(
            lastSuccess: last == null ? null : DateTime.fromMillisecondsSinceEpoch(last),
            pending: pending,
            rejected: rejected,
            running: scheduler?.running ?? false,
          ),
        );
      } while (again);
    } on Object catch (e, stack) {
      AppLogger.error('sync status failed', e, stack);
    } finally {
      computing = false;
    }
  }

  final subs = <StreamSubscription<Object?>>[
    db.tableUpdates().listen((_) => compute()),
    if (scheduler != null) scheduler.watchRunning().listen((_) => compute()),
  ];
  ref.onDispose(() {
    for (final sub in subs) {
      unawaited(sub.cancel());
    }
    unawaited(out.close());
  });
  unawaited(compute());
  return out.stream;
}

@Riverpod(keepAlive: true)
AccountDataEraser accountDataEraser(Ref ref) => AccountDataEraser(
  store: ref.watch(localDatabaseStoreProvider),
  open: ref.watch(openDatabasesProvider),
  registry: ref.watch(deviceRegistryProvider),
  isSignedIn: (userId) {
    final state = ref.read(authRepositoryProvider).current;
    return state is AuthSignedIn && state.userId == userId;
  },
);

/// Deletes the local database of an account the server says no longer
/// exists (spec §5.1; the `finan` it adopted stays: nobody confirmed that on
/// this device), and retries at start the deletions that failed
/// before. Kept alive by `SyncRunner` while cloud is on.
@Riverpod(keepAlive: true)
void accountGoneCleanup(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return;
  final eraser = ref.watch(accountDataEraserProvider);
  final sub = ref
      .watch(authRepositoryProvider)
      .watchAccountGone()
      .listen((userId) => unawaited(eraser.erase(userId)));
  ref.onDispose(sub.cancel);
  unawaited(eraser.retryPending());
}
