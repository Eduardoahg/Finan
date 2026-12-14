import '../../../core/result/result.dart';
import 'auth_mode.dart';
import 'auth_state.dart';

abstract interface class AuthRepository {
  Stream<AuthState> watchState();

  /// Latest known state, available synchronously.
  AuthState get current;

  /// Sends a 6-digit code to [email]. Invalid email → [ValidationFailure].
  /// In [AuthMode.signIn] an unknown email → [AccountNotFoundFailure].
  Future<Result<void>> requestCode(String email, {required AuthMode mode});

  /// Verifies the code. Invalid input → [ValidationFailure] (no network call).
  Future<Result<void>> verifyCode(String email, String code);

  /// Signs out. Local data is kept.
  Future<Result<void>> signOut();

  /// Deletes the server account, then signs out. Safe to retry on failure.
  Future<Result<void>> deleteAccount();
}
