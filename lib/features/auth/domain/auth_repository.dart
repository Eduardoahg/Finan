import '../../../core/result/result.dart';
import 'auth_mode.dart';
import 'auth_state.dart';

abstract interface class AuthRepository {
  Stream<AuthState> watchState();

  /// Latest known state, available synchronously.
  AuthState get current;

  /// Sends a 6-digit code to [email]. Invalid email → [ValidationFailure].
  /// In [AuthMode.signIn] an unknown email → [AccountNotFoundFailure].
  ///
  /// `Ok` means that a code is on its way: during [codeWait] the one already
  /// sent to [email] still works, so no other is sent.
  Future<Result<void>> requestCode(String email, {required AuthMode mode});

  /// How long until another code can be sent to [email]; zero if now.
  Duration codeWait(String email);

  /// Verifies the code. Invalid input → [ValidationFailure] (no network call).
  Future<Result<void>> verifyCode(String email, String code);

  /// Sends a code to the email of the signed-in account, to confirm that its
  /// owner is here. The session and [watchState] do not change.
  Future<Result<void>> requestIdentityCode();

  /// Verifies a code from [requestIdentityCode]. `Ok` only when it belongs to
  /// the signed-in account. [watchState] does not change.
  Future<Result<void>> confirmIdentity(String code);

  /// Signs out. Local data is kept.
  Future<Result<void>> signOut();

  /// Deletes the server account, then signs out. Safe to retry on failure.
  Future<Result<void>> deleteAccount();

  /// Emits the user id of an account the server says no longer exists
  /// (deleted, maybe from another device), right after its session was
  /// dropped. The app then deletes that account's local data. Never emitted
  /// for a network failure or an expired or revoked session.
  Stream<String> watchAccountGone();

  /// The server said that account [userId] no longer exists: drops its local
  /// session, if still held, and announces it on [watchAccountGone]. Ignored
  /// unless [userId] is the signed-in account or, with nobody signed in, the
  /// last one that was.
  Future<void> signOutGoneAccount(String userId);
}
