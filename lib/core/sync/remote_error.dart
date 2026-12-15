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
