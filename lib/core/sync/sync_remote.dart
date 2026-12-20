/// Row as the server stores it: snake_case keys, `bool` for booleans and an
/// ISO-8601 string in `server_updated_at`.
typedef RemoteRow = Map<String, Object?>;

/// Keyset position of the last pulled row of a table:
/// `(server_updated_at in UTC microseconds, id)`. A batch upsert stamps every
/// row with the same `now()`, so the timestamp alone cannot page; the id breaks
/// the tie. [start] (`id` empty) means "from the beginning".
class SyncCursor {
  const SyncCursor(this.serverUpdatedAtUs, this.id);

  static const start = SyncCursor(0, '');

  final int serverUpdatedAtUs;
  final String id;

  @override
  bool operator ==(Object other) =>
      other is SyncCursor && other.serverUpdatedAtUs == serverUpdatedAtUs && other.id == id;

  @override
  int get hashCode => Object.hash(serverUpdatedAtUs, id);

  @override
  String toString() => 'SyncCursor($serverUpdatedAtUs, $id)';
}

/// Outcome of pushing one row.
sealed class PushRowResult {
  const PushRowResult(this.id);

  /// Id of the row this result is about.
  final String id;
}

/// The server stored the row.
final class PushAccepted extends PushRowResult {
  const PushAccepted(super.id);
}

/// The server kept a newer version of the row: `sync_guard` dropped this
/// write because its `updated_at` was older than the stored one. The engine
/// fetches the server row and adopts it.
final class PushStale extends PushRowResult {
  const PushStale(super.id);
}

/// A unique natural key (not the id) is already taken by another live row
/// (SQLSTATE 23505).
final class PushDuplicateKey extends PushRowResult {
  const PushDuplicateKey(super.id);
}

/// The server refused the row (CHECK, foreign key, RLS or another 4xx).
/// [code] is the SQLSTATE or PostgREST code; it never carries row data. The
/// refusal is for good except for a missing parent (`missingParentCode`),
/// which the engine retries.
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
  const SyncAuthException([this.message = 'auth error']) : accountGone = false;

  /// The server says the session's user no longer exists.
  const SyncAuthException.accountGone([this.message = 'account no longer exists'])
    : accountGone = true;

  final String message;

  /// The server says the session's user no longer exists (see
  /// `isAccountGoneError`): the account was deleted.
  final bool accountGone;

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

  /// Rows of [table] strictly after [since] in `(server_updated_at, id)`
  /// order, oldest first, at most [limit].
  Future<List<RemoteRow>> pull(String table, {required SyncCursor since, required int limit});

  /// Upserts [rows] by id. One result per row, in order. A row the server
  /// dropped as older than its stored version is [PushStale].
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows);

  /// The row of [table] with [id] (live or tombstone); null when none.
  Future<RemoteRow?> fetchById(String table, String id);

  /// The row of [table] holding [key] (natural-key column to value, without
  /// `user_id`): the live row if there is one, else the most recently updated
  /// tombstone; null when none.
  Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key);
}
