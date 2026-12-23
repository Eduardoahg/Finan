import '../db/app_database.dart';
import '../logging/app_logger.dart';
import '../utils/clock.dart';
import 'local_sync_store.dart';
import 'pending_row.dart';
import 'remote_error.dart';
import 'remote_row_applier.dart';
import 'row_codec.dart';
import 'sync_meta_keys.dart';
import 'sync_remote.dart';
import 'sync_report.dart';
import 'sync_tables.dart';
import 'table_puller.dart';

/// Push/pull engine for one account database (spec §5.3–§5.4b,
/// ARCHITECTURE §6.2). Pure Dart: no Flutter, no Supabase.
///
/// A cycle: read the server clock (skew), push pending rows parents first,
/// pull every table parents first, reconcile installments, record success.
/// Network and session failures stop the cycle with `completed = false`;
/// pending rows stay pending and cursors stay where the last stored page
/// left them.
class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required SyncRemote remote,
    required this._userId,
    required this._nowMs,
    ClockSkew? skew,
  }) : _db = db,
       _remote = remote,
       _skew = skew ?? ClockSkew(),
       _store = LocalSyncStore(db) {
    _applier = RemoteRowApplier(
      _store,
      _stamp,
      userId: _userId,
      // A local edit must outrank every version this device has seen, even
      // one stamped by a device whose clock ran ahead.
      onStampSeen: (stamp) => _skew.restore(highWaterMs: stamp),
    );
    _puller = TablePuller(
      db: db,
      store: _store,
      remote: remote,
      applier: _applier,
      onPageStored: _saveHighWater,
    );
  }

  static const pushBatchSize = 200;
  static const _codec = RowCodec();

  final AppDatabase _db;
  final SyncRemote _remote;
  final String _userId;
  final int Function() _nowMs;

  /// Shared with the app's [Clock] (`clockSkewProvider`), so the skew this
  /// engine measures corrects every repository stamp and the engine's own
  /// stamps share one high-water mark with them.
  final ClockSkew _skew;
  final LocalSyncStore _store;
  late final RemoteRowApplier _applier;
  late final TablePuller _puller;
  Future<SyncReport>? _running;

  /// Runs one full cycle. Never two at once: a call during a cycle gets the
  /// running cycle's future.
  Future<SyncReport> syncOnce() => _running ??= _cycle().whenComplete(() => _running = null);

  /// Rows waiting for upload in every synced table.
  Future<int> pendingCount() => _store.countState(1);

  /// The rows behind [pendingCount], each with its stamp.
  Future<Set<PendingRow>> pendingSnapshot() => _store.pendingSnapshot();

  /// Rows the server refused for good in every synced table.
  Future<int> rejectedCount() => _store.countState(2);

  /// Device time (UTC ms) of the last complete cycle; null if none yet.
  Future<int?> lastSuccessMs() async =>
      int.tryParse(await _store.readMeta(SyncMetaKeys.lastSuccessMs) ?? '');

  int _stamp() => _skew.stamp(_nowMs());

  /// Skew measured at the midpoint of the round trip, which halves the error
  /// that latency adds: `server − (t0 + t1) / 2`.
  static int skewAtMidpoint({required int serverMs, required int t0, required int t1}) =>
      serverMs - (t0 + t1) ~/ 2;

  Future<void> _saveHighWater() =>
      _store.writeMeta(SyncMetaKeys.stampHighWaterMs, '${_skew.highWaterMs}');

  Future<SyncReport> _cycle() async {
    final tally = _Tally();
    try {
      final t0 = _nowMs();
      final serverMs = await _remote.serverNowMs();
      final skew = skewAtMidpoint(serverMs: serverMs, t0: t0, t1: _nowMs());
      _skew.measured(skew);
      await _store.writeMeta(SyncMetaKeys.clockSkewMs, '$skew');

      for (final table in syncTableOrder) {
        await _pushTable(table, tally);
      }
      for (final table in syncTableOrder) {
        final (:written, :held) = await _puller.pull(table);
        tally
          ..pulled += written
          ..held += held;
        if (table == 'loan_installments') {
          final orphans = await _store.tombstoneInstallmentsBeyondTerm(_stamp());
          if (orphans > 0) AppLogger.info('sync: $orphans installments past the term tombstoned');
        }
        if (table == 'loan_payments') {
          final voided = await _store.voidSupersededAutoPayments();
          if (voided > 0) AppLogger.info('sync: $voided rows of automatic payments tombstoned');
        }
      }

      await _saveHighWater();
      await _store.writeMeta(SyncMetaKeys.lastSuccessMs, '${_nowMs()}');
      AppLogger.info(
        'sync done: pushed ${tally.pushed}, pulled ${tally.pulled}, rejected ${tally.rejected}',
      );
      return tally.report(completed: true);
    } on SyncNetworkException {
      AppLogger.info('sync stopped: network');
      return tally.report(completed: false, failure: SyncFailure.network);
    } on SyncAuthException catch (e) {
      AppLogger.warning(e.accountGone ? 'sync stopped: account gone' : 'sync stopped: auth');
      return tally.report(completed: false, failure: SyncFailure.auth, accountGone: e.accountGone);
    } on Object catch (e, stack) {
      // AppLogger keeps only the error type in release builds.
      AppLogger.error('sync stopped', e, stack);
      return tally.report(completed: false, failure: SyncFailure.unexpected);
    }
  }

  /// Pushes the pending rows of [table] in batches. When a duplicate natural
  /// key was resolved, the table is pushed again (the loser's tombstone and
  /// repointed rows of the same table are pending now), at most 3 passes.
  Future<void> _pushTable(String table, _Tally tally) async {
    final info = _store.table(table);
    for (var pass = 0; pass < 3; pass++) {
      final ids = await _store.pendingIds(table);
      if (ids.isEmpty) return;
      var resolved = false;
      for (var i = 0; i < ids.length; i += pushBatchSize) {
        final end = i + pushBatchSize > ids.length ? ids.length : i + pushBatchSize;
        final rows = await _store.pendingRows(table, ids.sublist(i, end));
        if (rows.isEmpty) continue;
        // Every stamp about to reach the server is below the saved mark, so
        // after a restart no new stamp can fall behind them.
        await _saveHighWater();
        final results = await _remote.push(table, [
          for (final r in rows) _codec.toRemote(info, r, _userId),
        ]);
        final byId = {for (final r in rows) r['id']! as String: r};
        for (final result in results) {
          final row = byId[result.id];
          if (row == null) continue;
          final readUpdatedAt = row['updated_at']! as int;
          switch (result) {
            case PushAccepted():
              await _store.settlePushed(table, result.id, readUpdatedAt, 0);
              tally.pushed++;
            case PushRejected(code: missingParentCode):
              // Still pending: it uploads once its parent is on the server.
              AppLogger.info('sync push: a $table row waits for its parent');
            case PushRejected(:final code):
              await _store.settlePushed(table, result.id, readUpdatedAt, 2);
              tally.rejected++;
              AppLogger.warning('sync push rejected: $table code=$code');
            case PushStale():
              await _adoptServerRow(table, result.id);
              tally.stale++;
            case PushDuplicateKey():
              if (await _resolveDuplicate(table, row)) resolved = true;
          }
        }
      }
      if (!resolved) return;
    }
  }

  /// The server dropped our write of [id] because it holds a newer version
  /// (`sync_guard`). That version may already be behind the pull cursor (an
  /// earlier write of this device), so it is fetched and stored now: the
  /// device converges to the server's last-write-wins winner. If it cannot
  /// be applied (row gone, or parents not local), the row stays pending.
  Future<void> _adoptServerRow(String table, String id) async {
    final server = await _remote.fetchById(table, id);
    if (server == null) return;
    final incoming = _codec.fromRemote(_store.table(table), server);
    await _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      if ((await _store.blockedRows(table, [incoming])).isNotEmpty) return;
      await _applier.apply(table, incoming);
      await _saveHighWater();
    });
    AppLogger.info('sync: stale write in $table replaced by the server row');
  }

  /// The server already holds a natural key of [local] under another id: the
  /// server row wins (spec §5.4b). Returns false when it cannot be applied
  /// now (server row not found, or its parents are not local yet); the row
  /// stays pending and the pull of this cycle or the next one settles it.
  Future<bool> _resolveDuplicate(String table, LocalRow local) async {
    final info = _store.table(table);
    final asRemote = _codec.toRemote(info, local, _userId);
    for (final key in naturalKeys[table] ?? const <List<String>>[]) {
      if (key.any((c) => asRemote[c] == null)) continue;
      final server = await _remote.findByNaturalKey(table, {for (final c in key) c: asRemote[c]});
      if (server == null || server['id'] == local['id']) continue;
      final incoming = _codec.fromRemote(info, server);
      final id = local['id']! as String;
      final known = isLinkKey(table, key) && await _remote.fetchById(table, id) != null;
      final applied = await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        if ((await _store.blockedRows(table, [incoming])).isNotEmpty) return false;
        final stored = await _applier.apply(table, incoming, onServer: {if (known) id});
        await _saveHighWater();
        return stored;
      });
      AppLogger.info('sync: duplicate key in $table resolved for the server row: $applied');
      return applied;
    }
    return false;
  }
}

class _Tally {
  int pushed = 0;
  int pulled = 0;
  int rejected = 0;
  int stale = 0;
  int held = 0;

  SyncReport report({required bool completed, SyncFailure? failure, bool accountGone = false}) =>
      SyncReport(
        pushed: pushed,
        pulled: pulled,
        rejected: rejected,
        stale: stale,
        held: held,
        completed: completed,
        failure: failure,
        accountGone: accountGone,
      );
}
