import '../logging/app_logger.dart';
import 'local_sync_store.dart';

/// Writes one server row into the local database: last-write-wins by
/// `updated_at`, and the natural-key rule of spec §5.4b (the server row
/// wins). Call it inside a transaction with `PRAGMA defer_foreign_keys = ON`:
/// a re-key moves children and parent in two statements.
class RemoteRowApplier {
  RemoteRowApplier(this._store, this._stamp, {this.userId, this.onStampSeen});

  final LocalSyncStore _store;

  /// Account this database belongs to. Rows of another account (a session
  /// that changed under the engine) are never written; null skips the check.
  final String? userId;

  /// Gets the `updated_at` of every server row received, so later local
  /// stamps stay above it.
  final void Function(int updatedAt)? onStampSeen;

  /// Whether [row] carries a `user_id` of another account.
  bool isForeign(LocalRow row) {
    final owner = row['user_id'];
    return userId != null && owner != null && owner != userId;
  }

  /// Stamp for rows the engine changes locally (device clock + skew).
  final int Function() _stamp;

  /// Stores [incoming] (a local-shaped server row) with `sync_state = 0`.
  /// Returns false when the local row has an edit the server does not hold
  /// (pending or rejected) with a newer `updated_at`: it is kept as it is.
  ///
  /// A local row with another id that holds a natural key of [incoming]
  /// loses: if it is pending (never settled with the server), its synced
  /// children are repointed to [incoming]; then
  /// - for keys that are only a link ([isLinkKey]), when the server knows the
  ///   loser (it is synced, or its id is in [onServer]): it only loses the
  ///   link. An expense of its own is never deleted for a purchase;
  /// - for keys that only bind live rows: it becomes a tombstone. It is pushed
  ///   (`sync_state = 1`) if it was pending. A synced loser is a server row
  ///   that no longer holds the key there, so its newer version is on its way:
  ///   nothing is pushed, or it would replace that version everywhere;
  /// - for keys that bind tombstones too ([isTombstoneKey]): a tombstone
  ///   holding the key could neither be stored next to the server row nor
  ///   pushed, and the loser never reached the server (the server key is
  ///   unique even among tombstones). If the server row is not local yet, the
  ///   loser takes its id (re-key, children always follow) and is then
  ///   overwritten with the server version, so nothing is deleted. Otherwise the loser becomes a
  ///   local-only tombstone (`sync_state = 0`) and its nullable key columns
  ///   are cleared.
  Future<bool> apply(String table, LocalRow incoming, {Set<String> onServer = const {}}) async {
    if (isForeign(incoming)) {
      AppLogger.warning('sync: a $table row of another account was skipped');
      return false;
    }
    onStampSeen?.call(incoming['updated_at']! as int);
    final id = incoming['id']! as String;
    final existing = await _store.byId(table, id);
    if (existing != null &&
        existing['sync_state'] != 0 &&
        (existing['updated_at']! as int) > (incoming['updated_at']! as int)) {
      return false;
    }
    final losers = <String, List<List<String>>>{};
    for (final (key, other) in await _store.collisions(table, incoming)) {
      losers.putIfAbsent(other, () => []).add(key);
    }
    var serverRowIsLocal = existing != null;
    for (final MapEntry(key: loser, value: keys) in losers.entries) {
      final now = _stamp();
      // A synced loser is a server row: its own tombstone and its children's
      // new references come from the device that resolved it.
      final loserPending = (await _store.byId(table, loser))?['sync_state'] != 0;
      final tombstoneKeys = keys.where((k) => isTombstoneKey(table, k)).toList();
      if (tombstoneKeys.isNotEmpty && !serverRowIsLocal) {
        // The id changes: children must follow, or the local foreign keys
        // break at commit.
        await _store.repoint(table, loser, id, now);
        await _store.rekey(table, loser, id);
        serverRowIsLocal = true;
        continue;
      }
      if (keys.every((k) => isLinkKey(table, k)) && (!loserPending || onServer.contains(loser))) {
        for (final key in keys) {
          await _store.clearKey(table, loser, key, stamp: loserPending ? now : null);
        }
        continue;
      }
      if (loserPending) await _store.repoint(table, loser, id, now);
      if (tombstoneKeys.isEmpty) {
        await _store.tombstone(table, loser, now, syncState: loserPending ? 1 : 0);
      } else {
        await _store.tombstone(table, loser, now, syncState: 0);
        for (final key in tombstoneKeys) {
          await _store.clearKey(table, loser, key);
        }
      }
    }
    await _store.upsert(table, incoming, syncState: 0);
    return true;
  }
}
