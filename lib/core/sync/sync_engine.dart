import '../db/app_database.dart';
import '../logging/app_logger.dart';
import '../utils/clock.dart';
import 'local_sync_store.dart';
import 'remote_row_applier.dart';
import 'row_codec.dart';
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
       _skew = skew,
       _store = LocalSyncStore(db) {
    _skewMs = skew?.ms ?? 0;
    _applier = RemoteRowApplier(_store, _stamp);
    _puller = TablePuller(db: db, store: _store, remote: remote, applier: _applier);
  }

  static const pushBatchSize = 200;
  static const skewKey = 'sync.clock_skew_ms';
  static const lastSuccessKey = 'sync.last_success_ms';
  static const _codec = RowCodec();

  final AppDatabase _db;
  final SyncRemote _remote;
  final String _userId;
  final int Function() _nowMs;
  final ClockSkew? _skew;
  final LocalSyncStore _store;
  late final RemoteRowApplier _applier;
  late final TablePuller _puller;
  late int _skewMs;
  Future<SyncReport>? _running;

  /// Loads the last measured skew into [skew], so local stamps are corrected
  /// from the first write after the account database opens.
  /// Best effort: a failure keeps the current skew (the next cycle measures
  /// it again).
  static Future<void> restoreClockSkew(AppDatabase db, ClockSkew skew) async {
    try {
      final value = await LocalSyncStore(db).readMeta(skewKey);
      final ms = value == null ? null : int.tryParse(value);
      if (ms != null) skew.ms = ms;
    } on Object catch (e) {
      AppLogger.warning('sync: clock skew not restored (${e.runtimeType})');
    }
  }

  /// Runs one full cycle. Never two at once: a call during a cycle gets the
  /// running cycle's future.
  Future<SyncReport> syncOnce() => _running ??= _cycle().whenComplete(() => _running = null);

  /// Rows waiting for upload in every synced table.
  Future<int> pendingCount() => _store.countState(1);

  /// Rows the server refused for good in every synced table.
  Future<int> rejectedCount() => _store.countState(2);

  int _stamp() => _nowMs() + _skewMs;

  Future<SyncReport> _cycle() async {
    final tally = _Tally();
    try {
      final serverMs = await _remote.serverNowMs();
      _skewMs = serverMs - _nowMs();
      _skew?.ms = _skewMs;
      await _store.writeMeta(skewKey, '$_skewMs');

      for (final table in syncTableOrder) {
        await _pushTable(table, tally);
      }
      for (final table in syncTableOrder) {
        tally.pulled += await _puller.pull(table);
        if (table == 'loan_installments') {
          final orphans = await _store.tombstoneInstallmentsBeyondTerm(_stamp());
          if (orphans > 0) AppLogger.info('sync: $orphans installments past the term tombstoned');
        }
      }

      await _store.writeMeta(lastSuccessKey, '${_nowMs()}');
      AppLogger.info(
        'sync done: pushed ${tally.pushed}, pulled ${tally.pulled}, rejected ${tally.rejected}',
      );
      return tally.report(completed: true);
    } on SyncNetworkException {
      AppLogger.info('sync stopped: network');
      return tally.report(completed: false, failure: SyncFailure.network);
    } on SyncAuthException {
      AppLogger.warning('sync stopped: auth');
      return tally.report(completed: false, failure: SyncFailure.auth);
    } on Object catch (e, stack) {
      // Only the type: messages of storage errors can carry row values.
      AppLogger.error('sync stopped: ${e.runtimeType}', e.runtimeType, stack);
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
            case PushRejected(:final code):
              await _store.settlePushed(table, result.id, readUpdatedAt, 2);
              tally.rejected++;
              AppLogger.warning('sync push rejected: $table code=$code');
            case PushDuplicateKey():
              if (await _resolveDuplicate(table, row)) resolved = true;
          }
        }
      }
      if (!resolved) return;
    }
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
      final applied = await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        if ((await _store.blockedRows(table, [incoming])).isNotEmpty) return false;
        return _applier.apply(table, incoming);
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

  SyncReport report({required bool completed, SyncFailure? failure}) => SyncReport(
    pushed: pushed,
    pulled: pulled,
    rejected: rejected,
    completed: completed,
    failure: failure,
  );
}
