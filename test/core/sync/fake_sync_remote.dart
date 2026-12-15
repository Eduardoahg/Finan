import 'package:finan_app/core/sync/row_codec.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/core/sync/sync_tables.dart';

/// In-memory stand-in for the Supabase project: one set of tables per user,
/// shared by every [FakeSyncRemote] built on it (two devices of one account,
/// or two accounts).
class FakeSyncServer {
  FakeSyncServer({int Function()? clock}) : clock = clock ?? (() => 1000000000000);

  /// Server clock in UTC ms; also the floor of `server_updated_at`.
  int Function() clock;

  final Map<String, Map<String, Map<String, RemoteRow>>> _data = {};
  int _lastStamp = 0;

  Map<String, RemoteRow> table(String userId, String table) =>
      _data.putIfAbsent(userId, () => {}).putIfAbsent(table, () => {});

  /// A new `now()` in UTC microseconds, strictly greater than the previous
  /// one (one per transaction, as Postgres does).
  int nextStamp() {
    final now = clock() * 1000;
    _lastStamp = now > _lastStamp ? now : _lastStamp + 1;
    return _lastStamp;
  }
}

/// [SyncRemote] over a [FakeSyncServer], mirroring what the server enforces:
/// RLS owner check, `sync_guard` last-write-wins, natural-key uniqueness and
/// foreign keys. Meant for the sync engine tests.
class FakeSyncRemote implements SyncRemote {
  FakeSyncRemote({FakeSyncServer? server, this.userId = 'user-1', this.sharedBatchStamp = true})
    : server = server ?? FakeSyncServer(),
      session = userId;

  final FakeSyncServer server;
  final String userId;

  /// When true (as on the real server, where `now()` is the transaction
  /// start) every row of one push shares the same `server_updated_at`.
  final bool sharedBatchStamp;

  /// User of the client's current session (`null`: signed out). Like the
  /// real remote, every call fails with [SyncAuthException] unless it is
  /// [userId].
  String? session;

  int? _switchOnCall;
  String? _switchTo;

  /// Changes [session] to [user] right before the [n]-th call from now on.
  void switchSessionOnCall(int n, String? user) {
    _switchOnCall = _calls + n;
    _switchTo = user;
  }

  int _calls = 0;
  int? _failOnCall;
  Exception _failure = const SyncNetworkException('simulated');

  /// Number of remote calls made so far.
  int get calls => _calls;

  /// Makes the [n]-th call from now on (1 = next) throw [error].
  void failOnCall(int n, {Exception error = const SyncNetworkException('simulated')}) {
    _failOnCall = _calls + n;
    _failure = error;
  }

  /// Live view of a table of this user, by id.
  Map<String, RemoteRow> rows(String table) => server.table(userId, table);

  void _tick() {
    _calls++;
    if (_switchOnCall == _calls) {
      _switchOnCall = null;
      session = _switchTo;
    }
    if (session != userId) throw const SyncAuthException('session is not the bound account');
    if (_failOnCall == _calls) {
      _failOnCall = null;
      throw _failure;
    }
  }

  @override
  Future<int> serverNowMs() async {
    _tick();
    return server.clock();
  }

  @override
  Future<bool> accountHasData() async {
    _tick();
    return [
      'accounts',
      'categories',
      'transactions',
      'user_settings',
    ].any((t) => rows(t).isNotEmpty);
  }

  @override
  Future<List<RemoteRow>> pull(
    String table, {
    required SyncCursor since,
    required int limit,
  }) async {
    _tick();
    bool after(RemoteRow r) {
      final us = serverUpdatedAtUs(r);
      return us > since.serverUpdatedAtUs ||
          (us == since.serverUpdatedAtUs && (r['id']! as String).compareTo(since.id) > 0);
    }

    int order(RemoteRow a, RemoteRow b) {
      final byTime = serverUpdatedAtUs(a).compareTo(serverUpdatedAtUs(b));
      return byTime != 0 ? byTime : (a['id']! as String).compareTo(b['id']! as String);
    }

    final matching = rows(table).values.where(after).toList()..sort(order);
    return [for (final r in matching.take(limit)) Map<String, Object?>.of(r)];
  }

  @override
  Future<List<PushRowResult>> push(String table, List<RemoteRow> pushed) async {
    _tick();
    final batchStamp = server.nextStamp();
    return [for (final row in pushed) _pushOne(table, row, sharedBatchStamp ? batchStamp : null)];
  }

  PushRowResult _pushOne(String table, RemoteRow row, int? batchStamp) {
    final id = row['id']! as String;
    if (row['user_id'] != userId) return PushRejected(id, '42501');
    final store = rows(table);
    final existing = store[id];
    if (existing != null && (row['updated_at']! as int) < (existing['updated_at']! as int)) {
      return PushStale(id); // sync_guard drops the stale write (no row returned)
    }
    if (_missingParent(table, row)) return PushRejected(id, '23503');
    if (_duplicateKey(table, row, id)) return PushDuplicateKey(id);
    final stored = Map<String, Object?>.of(row);
    if (existing != null) {
      stored['created_at'] = existing['created_at'];
    }
    stored['server_updated_at'] = usToIso(batchStamp ?? server.nextStamp());
    store[id] = stored;
    return PushAccepted(id);
  }

  bool _missingParent(String table, RemoteRow row) {
    for (final fk in syncForeignKeys) {
      if (fk.childTable != table) continue;
      final value = row[fk.column];
      if (value != null && !rows(fk.parentTable).containsKey(value)) return true;
    }
    return false;
  }

  bool _duplicateKey(String table, RemoteRow row, String id) {
    final isLive = row['deleted_at'] == null;
    for (final key in naturalKeys[table] ?? const <List<String>>[]) {
      final tombstones = _bindsTombstones(table, key);
      if (!isLive && !tombstones) continue;
      if (key.any((c) => row[c] == null)) continue;
      for (final other in rows(table).values) {
        if (other['id'] == id) continue;
        if (!tombstones && other['deleted_at'] != null) continue;
        if (key.every((c) => other[c] == row[c])) return true;
      }
    }
    return false;
  }

  bool _bindsTombstones(String table, List<String> key) =>
      (tombstoneNaturalKeys[table] ?? const <List<String>>[]).any((k) => k.join() == key.join());

  @override
  Future<RemoteRow?> fetchById(String table, String id) async {
    _tick();
    final row = rows(table)[id];
    return row == null ? null : Map<String, Object?>.of(row);
  }

  @override
  Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key) async {
    _tick();
    final matches = rows(table).values
        .where((r) => key.entries.every((e) => r[e.key] == e.value))
        .toList();
    if (matches.isEmpty) return null;
    final live = matches.where((r) => r['deleted_at'] == null);
    if (live.isNotEmpty) return Map<String, Object?>.of(live.first);
    matches.sort((a, b) => (b['updated_at']! as int).compareTo(a['updated_at']! as int));
    return Map<String, Object?>.of(matches.first);
  }
}
