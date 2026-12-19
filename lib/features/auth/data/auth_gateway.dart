import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException;

/// Thin boundary over the auth backend. Methods throw on failure; the
/// repository maps exceptions to `Failure`s.
abstract interface class AuthGateway {
  /// Current user, `null` when signed out. Emits the current value first.
  ///
  /// A refused session refresh drops the session and emits `null`, without
  /// the reason; a transient refresh failure is an error event, and the
  /// stream goes on after it.
  Stream<({String email, String userId})?> watchUser();

  /// Current user from the stored session, `null` when signed out.
  ({String email, String userId})? get currentUser;

  /// Asks the server about the user of the session held now, or of the last
  /// one if the client dropped it by itself. Throws the server's refusal.
  /// Does nothing when that session was not [userId]'s or ended in
  /// [signOut] or [signOutLocal].
  Future<void> checkUser(String userId);

  Future<void> sendOtp(String email, {required bool createUser});

  Future<void> verifyOtp(String email, String token);

  Future<void> signOut();

  /// Calls the `delete_my_account` RPC only. The repository signs out
  /// afterwards (and only if this succeeded).
  Future<void> callDeleteMyAccount();

  /// Drops the local session without a server call (used after the account
  /// is deleted, when the server session no longer exists).
  Future<void> signOutLocal();
}

/// No connection, transport failure or timeout at the gateway boundary.
class GatewayNetworkException implements Exception {
  const GatewayNetworkException();
}

/// Default time limit for any gateway call.
const Duration gatewayTimeout = Duration(seconds: 15);

/// Runs [op] with a time limit. [AuthException] (which already covers gotrue's
/// transport errors as `AuthRetryableFetchException`) and
/// [PostgrestException] pass through; a timeout or any other error is a
/// [GatewayNetworkException]. Does not rely on runtime type names.
Future<T> guardNetwork<T>(
  Future<T> Function() op, {
  Duration timeout = gatewayTimeout,
}) async {
  try {
    return await op().timeout(timeout);
  } on AuthException {
    rethrow;
  } on PostgrestException {
    rethrow;
  } on Object {
    throw const GatewayNetworkException();
  }
}
