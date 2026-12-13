import '../../../core/result/result.dart';
import 'auth_state.dart';

abstract interface class AuthRepository {
  Stream<AuthState> watchState();

  /// Sends a 6-digit code to [email]. Invalid email → [ValidationFailure].
  Future<Result<void>> requestCode(String email);

  /// Verifies the code. Invalid input → [ValidationFailure] (no network call).
  Future<Result<void>> verifyCode(String email, String code);

  /// Signs out. Local data is kept.
  Future<Result<void>> signOut();

  /// Deletes the server account, then signs out. Safe to retry on failure.
  Future<Result<void>> deleteAccount();
}
