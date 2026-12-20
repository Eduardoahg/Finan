import '../db/app_database.dart';
import '../logging/app_logger.dart';
import 'local_sync_store.dart';
import 'remote_row_applier.dart';
import 'row_codec.dart';
import 'sync_remote.dart';

/// Pulls one table, page by page, with a keyset cursor (ARCHITECTURE §6.2).
///
/// - A cycle starts 5 s before the stored cursor (`(cursorUs − 5 s, '')`) to
///   catch rows whose transaction committed late; later pages continue from
///   the exact `(server_updated_at, id)` of the last row received.
/// - Each page is written in one transaction together with its cursor, so a
///   failure never moves the cursor past rows that were not stored.
/// - A row whose parent is not local yet (a child that arrives before its
///   parent, or a race with a parent created after its table was pulled) is
///   held and retried with every later page of the table. The cursor never
///   passes a held row: if the table ends with rows still held, the next
///   cycle reads them again. Nothing is dropped.
class TablePuller {
  TablePuller({
    required this._db,
    required this._store,
    required this._remote,
    required this._applier,
    this._onPageStored,
    this.pageSize = 500,
  });

  static const overlapUs = 5000000;
  static const _codec = RowCodec();

  final AppDatabase _db;
  final LocalSyncStore _store;
  final SyncRemote _remote;
  final RemoteRowApplier _applier;
  final int pageSize;

  /// Runs at the end of each page's transaction.
  final Future<void> Function()? _onPageStored;

  /// Pulls [table] to the end. Returns how many server rows were written and
  /// how many are still held for a missing parent.
  Future<({int written, int held})> pull(String table) async {
    final info = _store.table(table);
    final stored = await _store.readCursor(table);
    var committed = stored ?? SyncCursor.start;
    var since = stored == null
        ? SyncCursor.start
        : SyncCursor(_max(0, stored.serverUpdatedAtUs - overlapUs), '');
    final held = <String, LocalRow>{};
    // Rows received but not yet behind the cursor, in stream order.
    final unsettled = <(SyncCursor, String)>[];
    SyncCursor? settled;
    var written = 0;

    while (true) {
      final page = await _remote.pull(table, since: since, limit: pageSize);
      if (page.isEmpty && held.isEmpty) break;
      final positions = [
        for (final r in page) SyncCursor(serverUpdatedAtUs(r), r['id']! as String),
      ];
      final decoded = [for (final r in page) _codec.fromRemote(info, r)];
      // Defensive: rows of another account never reach this database. Their
      // positions still move the cursor.
      final incoming = [
        for (final row in decoded)
          if (!_applier.isForeign(row)) row,
      ];
      if (incoming.length < decoded.length) {
        AppLogger.warning(
          'sync pull $table: ${decoded.length - incoming.length} rows of another account skipped',
        );
      }

      await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        for (final row in incoming) {
          held.remove(row['id']); // a newer version supersedes a held one
        }
        final batch = [...held.values, ...incoming];
        final blocked = await _store.blockedRows(table, batch);
        for (final row in batch) {
          final id = row['id']! as String;
          if (blocked.contains(id)) {
            held[id] = row;
            continue;
          }
          held.remove(id);
          if (await _applier.apply(table, row)) written++;
        }

        unsettled.addAll([for (final p in positions) (p, p.id)]);
        var i = 0;
        while (i < unsettled.length && !held.containsKey(unsettled[i].$2)) {
          settled = unsettled[i].$1;
          i++;
        }
        unsettled.removeRange(0, i);
        final next = unsettled.isEmpty
            ? _later(committed, settled ?? committed)
            : settled ?? SyncCursor(unsettled.first.$1.serverUpdatedAtUs, '');
        if (next != committed) {
          await _store.writeCursor(table, next);
          committed = next;
        }
        await _onPageStored?.call();
      });

      if (page.isNotEmpty) since = positions.last;
      if (page.length < pageSize) break;
    }

    if (held.isNotEmpty) {
      AppLogger.warning('sync pull $table: ${held.length} rows wait for a parent');
    }
    if (written > 0) AppLogger.debug('sync pull $table: $written rows');
    return (written: written, held: held.length);
  }

  static int _max(int a, int b) => a > b ? a : b;

  static SyncCursor _later(SyncCursor a, SyncCursor b) {
    final byTime = a.serverUpdatedAtUs.compareTo(b.serverUpdatedAtUs);
    if (byTime != 0) return byTime > 0 ? a : b;
    return a.id.compareTo(b.id) >= 0 ? a : b;
  }
}
