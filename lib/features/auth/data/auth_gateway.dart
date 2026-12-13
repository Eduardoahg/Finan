/// Thin boundary over the auth backend. Methods throw on failure; the
/// repository maps exceptions to `Failure`s.
abstract interface class AuthGateway {
  /// Current user, `null` when signed out. Emits the current value first.
  Stream<({String email, String userId})?> watchUser();

  Future<void> sendOtp(String email);

  Future<void> verifyOtp(String email, String token);

  Future<void> signOut();

  /// Calls the `delete_my_account` RPC, then signs out.
  Future<void> callDeleteMyAccount();
}
