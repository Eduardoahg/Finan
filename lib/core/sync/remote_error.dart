/// How the sync engine should treat a server error code.
enum RemoteErrorClass {
  /// Unique natural key taken (23505).
  duplicateKey,

  /// The row itself is refused for good (CHECK, FK, RLS, bad value).
  rejected,

  /// Session missing, expired or refused.
  auth,

  /// Anything else, including overload, timeouts, locks and server faults:
  /// retry later.
  network,
}

/// SQLSTATE of a foreign-key violation: the parent row is not on the server.
/// The row itself is fine, so the engine keeps it pending until its parent is
/// there (created mid-cycle, or refused and fixed later).
const String missingParentCode = '23503';

/// Classifies a PostgREST or SQLSTATE [code]. Only row-level classes are
/// permanent; every unknown code is retryable, so a transient failure can
/// never park a row as rejected.
RemoteErrorClass classifyRemoteError(String? code) {
  if (code == null || code.isEmpty) return RemoteErrorClass.network;
  if (code == '23505') return RemoteErrorClass.duplicateKey;
  if (code == '401' || code == 'PGRST301' || code == 'PGRST302' || code == 'PGRST303') {
    return RemoteErrorClass.auth;
  }
  // SQLSTATE codes have 5 characters; this keeps HTTP '429' out of class 42.
  final sqlState = code.length == 5;
  if (sqlState && (code.startsWith('22') || code.startsWith('23') || code.startsWith('42'))) {
    return RemoteErrorClass.rejected;
  }
  if (code.startsWith('PGRST1') || code.startsWith('PGRST2')) return RemoteErrorClass.rejected;
  return RemoteErrorClass.network;
}

/// Whether an auth answer says the signed-in user no longer exists (the
/// account was deleted, maybe from another device): code `user_not_found`, or
/// a 403 "User from sub claim in JWT does not exist". Only then may the app
/// delete that account's local data; a network failure or any other auth
/// refusal (expired or revoked session) never qualifies.
bool isAccountGoneError({String? code, String? statusCode, String? message}) {
  if (code == 'user_not_found') return true;
  return statusCode == '403' &&
      (message?.toLowerCase().contains('user from sub claim in jwt does not exist') ?? false);
}
