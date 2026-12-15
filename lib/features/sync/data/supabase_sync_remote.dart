import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/sync/row_codec.dart';
import '../../../core/sync/sync_remote.dart';

/// [SyncRemote] over the Supabase REST API. Thin on purpose: row shape lives
/// in `RowCodec`, ordering and conflict rules in the engine and the server.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._client);

  final SupabaseClient _client;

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
  Future<List<RemoteRow>> pull(String table, {required int sinceMs, required int limit}) =>
      _guard(() async {
        final rows = await _client
            .from(table)
            .select()
            .gt('server_updated_at', msToIso(sinceMs))
            .order('server_updated_at', ascending: true)
            .order('id', ascending: true)
            .limit(limit);
        return [for (final row in rows) Map<String, Object?>.from(row)];
      });

  @override
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows) async {
    if (rows.isEmpty) return const [];
    try {
      await _upsert(table, rows);
      return [for (final row in rows) PushAccepted(row['id']! as String)];
    } on PostgrestException catch (e) {
      // Network and session failures end the whole push; row-level refusals
      // are classified by retrying row by row.
      final failure = _asTransport(e);
      if (failure != null) throw failure;
    } on Object catch (e) {
      throw _transport(e);
    }
    final results = <PushRowResult>[];
    for (final row in rows) {
      final id = row['id']! as String;
      try {
        await _upsert(table, [row]);
        results.add(PushAccepted(id));
      } on PostgrestException catch (e) {
        final failure = _asTransport(e);
        if (failure != null) throw failure;
        results.add(
          e.code == '23505' ? PushDuplicateKey(id) : PushRejected(id, e.code ?? 'unknown'),
        );
      } on Object catch (e) {
        throw _transport(e);
      }
    }
    return results;
  }

  @override
  Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key) => _guard(() async {
    var query = _client.from(table).select();
    for (final entry in key.entries) {
      final value = entry.value;
      query = value == null ? query.isFilter(entry.key, null) : query.eq(entry.key, value);
    }
    final rows = await query.limit(2);
    if (rows.isEmpty) return null;
    final all = [for (final row in rows) Map<String, Object?>.from(row)];
    return all.firstWhere((r) => r['deleted_at'] == null, orElse: () => all.first);
  });

  Future<void> _upsert(String table, List<RemoteRow> rows) =>
      _client.from(table).upsert(rows, onConflict: 'id');

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on PostgrestException catch (e) {
      throw _asTransport(e) ?? SyncNetworkException('request failed (${e.code})');
    } on SyncNetworkException {
      rethrow;
    } on Object catch (e) {
      throw _transport(e);
    }
  }

  /// Maps session and availability errors; null when the error is about a row.
  Exception? _asTransport(PostgrestException e) {
    final code = e.code ?? '';
    if (code == 'PGRST301' || code == 'PGRST302' || code == '401') {
      return const SyncAuthException('session expired or refused');
    }
    if (code.length == 3 && code.startsWith('5')) {
      return SyncNetworkException('server error ($code)');
    }
    if (code.startsWith('08')) return SyncNetworkException('connection error ($code)');
    return null;
  }

  /// Anything that is not a Postgrest error is a transport problem. The
  /// message is the type only: it can embed URLs or row values.
  Exception _transport(Object e) {
    if (e is AuthException) return const SyncAuthException('session expired or refused');
    return SyncNetworkException(e.runtimeType.toString());
  }
}
