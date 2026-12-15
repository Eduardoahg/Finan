/// Row as the server stores it: snake_case keys, `bool` for booleans and an
/// ISO-8601 string in `server_updated_at`.
typedef RemoteRow = Map<String, Object?>;

/// Outcome of pushing one row.
sealed class PushRowResult {
  const PushRowResult(this.id);

  /// Id of the row this result is about.
  final String id;
}

/// The server stored the row, or ignored it because it already holds a newer
/// version (last-write-wins); either way there is nothing left to retry.
final class PushAccepted extends PushRowResult {
  const PushAccepted(super.id);
}

/// A unique natural key (not the id) is already taken by another live row
/// (SQLSTATE 23505).
final class PushDuplicateKey extends PushRowResult {
  const PushDuplicateKey(super.id);
}

/// The server refused the row for good (CHECK, foreign key, RLS or another
/// 4xx). [code] is the SQLSTATE or PostgREST code; it never carries row data.
final class PushRejected extends PushRowResult {
  const PushRejected(super.id, this.code);

  final String code;
}

/// No connection, timeout or server unavailable. Worth retrying later.
class SyncNetworkException implements Exception {
  const SyncNetworkException([this.message = 'network error']);

  final String message;

  @override
  String toString() => 'SyncNetworkException: $message';
}

/// The session is missing, expired or refused. The user must sign in again.
class SyncAuthException implements Exception {
  const SyncAuthException([this.message = 'auth error']);

  final String message;

  @override
  String toString() => 'SyncAuthException: $message';
}

/// What the sync engine needs from the server. Pure Dart: the Supabase
/// implementation lives in `features/sync/data`.
///
/// Network and session failures are thrown as [SyncNetworkException] and
/// [SyncAuthException]; per-row refusals are returned by [push].
abstract interface class SyncRemote {
  /// Server clock in UTC milliseconds.
  Future<int> serverNowMs();

  /// Whether the account already has rows in accounts, categories,
  /// transactions or user_settings.
  Future<bool> accountHasData();

  /// Rows of [table] with `server_updated_at > sinceMs`, oldest first, at most
  /// [limit].
  Future<List<RemoteRow>> pull(String table, {required int sinceMs, required int limit});

  /// Upserts [rows] by id. One result per row, in order.
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows);

  /// The row of [table] holding [key] (natural-key column to value, without
  /// `user_id`), preferring a live row; null when none.
  Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key);
}
