import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/sync/remote_error.dart';
import '../../../core/sync/row_codec.dart';
import '../../../core/sync/sync_remote.dart';

/// [SyncRemote] over the Supabase REST API. Thin on purpose: row shape lives
/// in `RowCodec`, ordering and conflict rules in the engine and the server.
///
/// Bound to one account: RLS filters by whatever session the client holds,
/// so every call first (and again after the request) checks that the
/// session is still [userId]'s, and throws [SyncAuthException] otherwise.
/// With no session RLS would answer "no rows" without an error, which a
/// download would take as complete.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(
    this._client, {
    required this.userId,
    this.requestTimeout = const Duration(seconds: 60),
  });

  final SupabaseClient _client;

  /// Account this remote reads and writes for.
  final String userId;

  /// How long one call may take. Neither the client nor the browser sets a
  /// limit, and cycles never overlap: without one, a connection that dies in
  /// silence would stop the sync until the app restarts. A write that did
  /// arrive is sent again without harm (upsert by id).
  final Duration requestTimeout;

  void _checkSession() {
    if (_client.auth.currentUser?.id != userId) throw _wrongSession;
  }

  static const _dataTables = ['accounts', 'categories', 'transactions', 'user_settings'];

  @override
  Future<int> serverNowMs() => _guard(() async {
    final value = await _client.rpc<Object?>('server_now');
    final ms = value is int ? value : int.tryParse('$value');
    if (ms != null) return ms;
    throw const SyncNetworkException('unexpected server_now response');
  });

  @override
  Future<bool> accountHasData() => _guard(() async {
    for (final table in _dataTables) {
      final rows = await _client.from(table).select('id').limit(1);
      if (rows.isNotEmpty) return true;
    }
    return false;
  });

  @override
  Future<List<RemoteRow>> pull(String table, {required SyncCursor since, required int limit}) =>
      _guard(() async {
        final rows = <RemoteRow>[];
        // 1. Rows that share the cursor's timestamp and come after its id.
        //    (The start cursor has no id: a uuid filter on '' would be invalid.)
        if (since.id.isNotEmpty) {
          final tied = await _client
              .from(table)
              .select()
              .eq('server_updated_at', usToIso(since.serverUpdatedAtUs))
              .gt('id', since.id)
              .order('id', ascending: true)
              .limit(limit);
          rows.addAll([for (final row in tied) Map<String, Object?>.from(row)]);
        }
        // 2. Rows with a later timestamp.
        if (rows.length < limit) {
          final later = await _client
              .from(table)
              .select()
              .gt('server_updated_at', usToIso(since.serverUpdatedAtUs))
              .order('server_updated_at', ascending: true)
              .order('id', ascending: true)
              .limit(limit - rows.length);
          rows.addAll([for (final row in later) Map<String, Object?>.from(row)]);
        }
        return rows;
      });

  @override
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows) async {
    if (rows.isEmpty) return const [];
    _checkSession();
    try {
      final stored = await _upsert(table, rows);
      return [
        for (final row in rows)
          stored.contains(row['id'])
              ? PushAccepted(row['id']! as String)
              : PushStale(row['id']! as String),
      ];
    } on PostgrestException catch (e) {
      // Session and transient failures end the whole push; only row-level
      // refusals are classified by retrying row by row.
      final kind = classifyRemoteError(e.code);
      if (kind == RemoteErrorClass.auth) throw _auth;
      if (kind == RemoteErrorClass.network) throw SyncNetworkException('server error (${e.code})');
    } on Object catch (e) {
      throw _transport(e);
    }
    final results = <PushRowResult>[];
    for (final row in rows) {
      final id = row['id']! as String;
      try {
        final stored = await _upsert(table, [row]);
        results.add(stored.contains(id) ? PushAccepted(id) : PushStale(id));
      } on PostgrestException catch (e) {
        // A session that ended meanwhile makes RLS refuse the row: that says
        // nothing about the row.
        _checkSession();
        results.add(switch (classifyRemoteError(e.code)) {
          RemoteErrorClass.duplicateKey => PushDuplicateKey(id),
          RemoteErrorClass.rejected => PushRejected(id, e.code ?? 'unknown'),
          RemoteErrorClass.auth => throw _auth,
          RemoteErrorClass.network => throw SyncNetworkException('server error (${e.code})'),
        });
      } on Object catch (e) {
        throw _transport(e);
      }
    }
    return results;
  }

  @override
  Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key) => _guard(() async {
    PostgrestFilterBuilder<List<Map<String, dynamic>>> matching() {
      var query = _client.from(table).select();
      for (final entry in key.entries) {
        final value = entry.value;
        query = value == null ? query.isFilter(entry.key, null) : query.eq(entry.key, value);
      }
      return query;
    }

    // The live row wins; otherwise the most recent tombstone.
    final live = await matching().isFilter('deleted_at', null).limit(1);
    if (live.isNotEmpty) return Map<String, Object?>.from(live.first);
    final any = await matching().order('updated_at', ascending: false).limit(1);
    return any.isEmpty ? null : Map<String, Object?>.from(any.first);
  });

  @override
  Future<RemoteRow?> fetchById(String table, String id) => _guard(() async {
    final row = await _client.from(table).select().eq('id', id).maybeSingle();
    return row == null ? null : Map<String, Object?>.from(row);
  });

  /// Upserts [rows] and returns the ids the server stored. `sync_guard`
  /// returns NULL for a write older than the stored row, so that row is
  /// missing from the returned representation.
  Future<Set<String>> _upsert(String table, List<RemoteRow> rows) async {
    _checkSession();
    final stored = await _client
        .from(table)
        .upsert(rows, onConflict: 'id')
        .select('id')
        .timeout(requestTimeout);
    _checkSession();
    return {for (final row in stored) row['id']! as String};
  }

  static const _auth = SyncAuthException('session expired or refused');
  static const _wrongSession = SyncAuthException('session is not the bound account');

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      _checkSession();
      final result = await body().timeout(requestTimeout);
      // The answer is only this account's if the session did not change
      // while the request ran.
      _checkSession();
      return result;
    } on SyncAuthException {
      rethrow;
    } on PostgrestException catch (e) {
      // Outside push there is no row to blame: anything but a session problem
      // is retried later.
      if (classifyRemoteError(e.code) == RemoteErrorClass.auth) throw _auth;
      throw SyncNetworkException('request failed (${e.code})');
    } on SyncNetworkException {
      rethrow;
    } on Object catch (e) {
      throw _transport(e);
    }
  }

  /// Anything that is not a Postgrest error is a transport problem. The
  /// message is the type only: it can embed URLs or row values.
  Exception _transport(Object e) {
    // Already classified (the bound-session check).
    if (e is SyncAuthException) return e;
    if (e is SyncNetworkException) return e;
    if (e is AuthException) return syncAuthExceptionFor(e);
    return SyncNetworkException(e.runtimeType.toString());
  }
}

/// The [SyncAuthException] for a gotrue error raised while the client
/// refreshed the session for a request. Flags a deleted account.
SyncAuthException syncAuthExceptionFor(AuthException e) =>
    isAccountGoneError(code: e.code, statusCode: e.statusCode, message: e.message)
    ? const SyncAuthException.accountGone()
    : SupabaseSyncRemote._auth;
