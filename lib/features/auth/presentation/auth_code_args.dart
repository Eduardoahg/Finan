import '../domain/auth_mode.dart';

/// `extra` passed to the code route: the normalized email and how it was requested.
class AuthCodeArgs {
  const AuthCodeArgs({required this.email, required this.mode});

  final String email;
  final AuthMode mode;
}
