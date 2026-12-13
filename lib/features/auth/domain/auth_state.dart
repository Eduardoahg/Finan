import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_state.freezed.dart';

/// Account state. [local] = no session (the app works fully offline).
@freezed
sealed class AuthState with _$AuthState {
  const factory AuthState.local() = AuthLocal;

  /// A one-time code was sent to [email] and is awaiting verification.
  const factory AuthState.codeSent(String email) = AuthCodeSent;

  const factory AuthState.signedIn({required String email, required String userId}) = AuthSignedIn;
}
