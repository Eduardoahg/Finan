import 'package:drift/drift.dart' hide DatabaseOpener;

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/local_database_store.dart';
import '../../../core/db/open_databases.dart';
import '../../../core/db/seed.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/sync/device_registry.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/sync/sync_meta_keys.dart';
import '../../../core/sync/sync_remote.dart';
import '../../../core/sync/sync_report.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/deterministic_ids.dart';
import '../domain/setup_outcome.dart';
import 'account_data_eraser.dart';

/// Prepares the local database of an account the first time it signs in on
/// this device (spec §5.2): keeps an existing one, adopts the pre-account
/// database, seeds a fresh one, or downloads the account from the server.
///
/// Every database it opens is closed again before [prepare] returns; the app
/// opens the account database only after [SetupReady], always with
/// `Seeder.none()` (seeding, when it applies, already happened here).
class AccountDatabaseBootstrap {
  AccountDatabaseBootstrap({
    required this._store,
    required this._registry,
    required this._remote,
    required this._open,
    required this._openDatabases,
    required this._eraser,
    required this._nowMs,
    ClockSkew? skew,
  }) : _skew = skew ?? ClockSkew();

  final LocalDatabaseStore _store;
  final DeviceRegistry _registry;
  final SyncRemote _remote;
  final DatabaseOpener _open;

  /// Every database opened here is registered, so a deletion that arrives
  /// during the setup can close it first.
  final OpenDatabases _openDatabases;
  final AccountDataEraser _eraser;
  final int Function() _nowMs;

  /// The app's shared skew (`clockSkewProvider`), so the download's stamps
  /// and the repositories' stamps share one high-water mark.
  final ClockSkew _skew;

  /// Cycles run while pulled rows still wait for a parent (`held`).
  static const _maxDownloadCycles = 3;

  /// Local `app_meta` key (not `sync.`) written in the same transaction as
  /// the legacy copy. While the device registry does not name the adopter
  /// yet (its write failed or the app died before it), every start of this
  /// account writes it again, so the legacy rows never go to a second
  /// account.
  static const adoptedLegacyKey = 'adopted_legacy';

  /// Setups under way, per account and process-wide: a second call for the
  /// same account (a retry, or a new bootstrap after a session flip) joins
  /// the running one instead of opening the same database twice.
  static final Map<String, Future<SetupOutcome>> _running = {};

  /// Never throws: every failure is an outcome.
  Future<SetupOutcome> prepare(String userId) =>
      _running[userId] ??= _guarded(userId).whenComplete(() {
        // A block body: returning the removed future would make the
        // completion wait for itself.
        _running.remove(userId);
      });

  Future<SetupOutcome> _guarded(String userId) async {
    try {
      return await _prepare(userId);
    } on Object catch (e, stack) {
      AppLogger.error('account setup failed', e, stack);
      return const SetupFailed();
    }
  }

  AppDatabase _opened(String name, Seeder seeder) {
    final db = _open(name, seeder);
    _openDatabases.opened(name, db);
    return db;
  }

  Future<SetupOutcome> _prepare(String userId) async {
    final name = accountDatabaseName(userId);
    await _eraser.accountReturned(userId);
    if (await _store.hasData(name)) {
      final meta = await _readMeta(name);
      if (meta.containsKey(adoptedLegacyKey)) await _recordAdoption(userId);
      if (!meta.containsKey(SyncMetaKeys.firstPullPending)) return const SetupReady();
      AppLogger.info('account setup: resuming the first download');
      return _download(name, userId);
    }

    final bool cloudHasData;
    try {
      cloudHasData = await _remote.accountHasData();
    } on SyncNetworkException {
      return const SetupNeedsConnection();
    } on SyncAuthException {
      return const SetupNeedsConnection();
    }
    if (cloudHasData) return _download(name, userId);

    // Empty account: start from a clean database (a leftover without a
    // settings row holds nothing worth keeping).
    await _store.delete(name);
    // The registry first: a legacy database adopted by another account is
    // not even opened (an open could migrate it).
    if (await _registry.legacyAdoptedBy() == null && await _store.hasData(legacyDatabaseName)) {
      return _adoptLegacy(name, userId);
    }
    final db = _opened(name, Seeder(userId: userId));
    try {
      // The first statement opens the database, which seeds it.
      await db.select(db.userSettings).get();
    } finally {
      await _openDatabases.close(name, db);
    }
    AppLogger.info('account setup: new account seeded');
    return const SetupReady();
  }

  /// The setup markers present in `app_meta` of [name].
  Future<Map<String, String>> _readMeta(String name) async {
    final db = _opened(name, const Seeder.none());
    try {
      final rows = await (db.select(
        db.appMeta,
      )..where((m) => m.key.isIn(const [SyncMetaKeys.firstPullPending, adoptedLegacyKey]))).get();
      return {for (final r in rows) r.key: r.value};
    } finally {
      await _openDatabases.close(name, db);
    }
  }

  /// Names [userId] as the adopter in the device registry, unless it already
  /// names someone. A failure is logged and retried on the next start.
  Future<void> _recordAdoption(String userId) async {
    try {
      if (await _registry.legacyAdoptedBy() != null) return;
      await _registry.markLegacyAdopted(userId);
      AppLogger.info('account setup: legacy adoption recorded');
    } on Object catch (e, stack) {
      AppLogger.error('recording the legacy adoption failed', e, stack);
    }
  }

  /// Pulls the whole account into [name], never seeded. A marker in
  /// `app_meta` says the download is unfinished until the pull completes, so
  /// a database cut off halfway is resumed, never taken as complete.
  Future<SetupOutcome> _download(String name, String userId) async {
    final db = _opened(name, const Seeder.none())..clockState = _skew;
    try {
      await db
          .into(db.appMeta)
          .insertOnConflictUpdate(
            AppMetaCompanion.insert(key: SyncMetaKeys.firstPullPending, value: '1'),
          );
      final engine = SyncEngine(
        db: db,
        remote: _remote,
        userId: userId,
        nowMs: _nowMs,
        skew: _skew,
      );
      SyncReport report;
      var cycles = 0;
      do {
        report = await engine.syncOnce();
        cycles++;
      } while (report.completed && report.held > 0 && cycles < _maxDownloadCycles);

      if (!report.completed) {
        return switch (report.failure) {
          SyncFailure.network || SyncFailure.auth => const SetupNeedsConnection(),
          _ => const SetupFailed(),
        };
      }
      await (db.delete(db.appMeta)..where((m) => m.key.equals(SyncMetaKeys.firstPullPending))).go();
      AppLogger.info('account setup: account downloaded');
      return SetupReady(hiddenLocalData: await _hasUnadoptedLegacy());
    } finally {
      await _openDatabases.close(name, db);
    }
  }

  /// Only decides whether to tell the user: a failure says nothing.
  Future<bool> _hasUnadoptedLegacy() async {
    try {
      return await _registry.legacyAdoptedBy() == null && await _store.hasData(legacyDatabaseName);
    } on Object catch (e, stack) {
      AppLogger.error('looking for unadopted local data failed', e, stack);
      return false;
    }
  }

  /// Copies every row of the legacy database into [name] in one transaction,
  /// assigning the account. The legacy database is only read. The adoption
  /// is recorded only after the copy committed; a failed copy leaves no
  /// account database behind.
  Future<SetupOutcome> _adoptLegacy(String name, String userId) async {
    final legacy = _opened(legacyDatabaseName, const Seeder.none());
    final target = _opened(name, const Seeder.none());
    var copied = false;
    try {
      await _copy(legacy, target, userId);
      copied = true;
    } on Object catch (e, stack) {
      AppLogger.error('legacy adoption failed', e, stack);
    } finally {
      await _openDatabases.close(legacyDatabaseName, legacy);
      await _openDatabases.close(name, target);
    }
    if (!copied) {
      await _store.delete(name);
      return const SetupFailed();
    }
    AppLogger.info('account setup: legacy database adopted');
    // The copy carries [adoptedLegacyKey]: if this write fails, the next
    // start of the account retries it.
    await _recordAdoption(userId);
    return const SetupReady();
  }

  Future<void> _copy(AppDatabase legacy, AppDatabase target, String userId) async {
    final targetTables = {for (final t in target.allTables) t.actualTableName: t};
    var maxUpdatedAt = 0;
    await target.transaction(() async {
      // Rows arrive table by table, not parents first: check the foreign
      // keys once, at commit.
      await target.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final source in legacy.allTables) {
        final tableName = source.actualTableName;
        // Cursors belong to an account's server history, never copied.
        if (tableName == legacy.syncCursors.actualTableName) continue;
        final dest = targetTables[tableName]!;
        final columns = {for (final c in dest.$columns) c.name};
        final isSettings = tableName == legacy.userSettings.actualTableName;
        var settingsSeen = false;

        final query = legacy.select(source);
        if (isSettings) {
          query.orderBy([(_) => OrderingTerm.asc(legacy.userSettings.createdAt)]);
        }
        for (final row in await query.get()) {
          final values = Map<String, Expression>.of((row as Insertable<dynamic>).toColumns(false));
          if (tableName == legacy.appMeta.actualTableName) {
            final key = (values['key']! as Variable<String>).value!;
            if (key.startsWith('sync.')) continue;
          }
          if (isSettings) {
            // One settings row per account, with the id every device derives.
            if (settingsSeen) {
              AppLogger.warning('legacy adoption: extra settings row skipped');
              continue;
            }
            settingsSeen = true;
            values['id'] = Variable<String>(DeterministicIds.userSettings(userId));
          }
          if (columns.contains('user_id')) values['user_id'] = Variable<String>(userId);
          if (columns.contains('sync_state')) values['sync_state'] = const Variable<int>(1);
          if (values['updated_at'] case Variable<int>(:final int value) when value > maxUpdatedAt) {
            maxUpdatedAt = value;
          }
          // `Never` because each table's insert checks the row type at
          // runtime and a raw column map is valid for any of them.
          await target.into(dest).insert(RawValuesInsertable<Never>(values));
        }
      }
      await target
          .into(target.appMeta)
          .insert(AppMetaCompanion.insert(key: adoptedLegacyKey, value: '1'));
      // Copied stamps came from this device's clock, maybe ahead of the
      // server's: no new stamp may fall behind them (ARCHITECTURE §6.2).
      await target
          .into(target.appMeta)
          .insertOnConflictUpdate(
            AppMetaCompanion.insert(key: SyncMetaKeys.stampHighWaterMs, value: '$maxUpdatedAt'),
          );
    });
    _skew.restore(highWaterMs: maxUpdatedAt);
  }
}
