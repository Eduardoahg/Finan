import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/auth/domain/auth_input.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';

/// In-memory [AuthRepository]. Like the real one, a repeated request for
/// the same email does not re-emit `codeSent`.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthState initial = const AuthState.local()}) : state = initial;

  AuthState state;

  /// The last account that was signed in.
  late String? _lastUserId = switch (state) {
    AuthSignedIn(:final userId) => userId,
    _ => null,
  };
  final _changes = StreamController<AuthState>.broadcast();
  final requested = <String>[];
  final verified = <(String, String)>[];
  var signOutCalls = 0;
  var deleteCalls = 0;
  Result<void> signOutResult = const Ok(null);

  /// The SDK drops the session even when the server then fails.
  bool signOutEndsSession = true;
  final modes = <AuthMode>[];
  Result<void> requestResult = const Ok(null);
  Result<void> verifyResult = const Ok(null);
  Result<void> deleteResult = const Ok(null);
  Completer<void>? deleteGate;
  final _gone = StreamController<String>.broadcast();

  void emit(AuthState s) {
    if (state case AuthSignedIn(:final userId)) _lastUserId = userId;
    state = s;
    _changes.add(s);
  }

  @override
  AuthState get current => state;

  @override
  Stream<AuthState> watchState() => Stream.multi((c) {
    c.add(state);
    final sub = _changes.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });

  @override
  Future<Result<void>> requestCode(String email, {required AuthMode mode}) async {
    requested.add(normalizeEmail(email) ?? email);
    modes.add(mode);
    final r = requestResult;
    if (r is Ok<void> && state is! AuthCodeSent) emit(AuthState.codeSent(email));
    return r;
  }

  Duration wait = const Duration(seconds: 60);

  @override
  Duration codeWait(String email) => wait;

  @override
  Future<Result<void>> verifyCode(String email, String code) async {
    final clean = normalizeOtp(code);
    if (clean == null) {
      return const Err(ValidationFailure({'code': 'El código tiene 6 dígitos'}));
    }
    verified.add((email, clean));
    final r = verifyResult;
    if (r is Ok<void>) emit(AuthState.signedIn(email: email, userId: 'u1'));
    return r;
  }

  var identityRequests = 0;
  Result<void> identityRequestResult = const Ok(null);
  Result<void> identityResult = const Ok(null);

  @override
  Future<Result<void>> requestIdentityCode() async {
    identityRequests++;
    return identityRequestResult;
  }

  @override
  Future<Result<void>> confirmIdentity(String code) async => identityResult;

  @override
  Future<Result<void>> signOut() async {
    signOutCalls++;
    if (signOutEndsSession) emit(const AuthState.local());
    return signOutResult;
  }

  @override
  Stream<String> watchAccountGone() => _gone.stream;

  @override
  Future<void> signOutGoneAccount(String userId) async {
    final s = state;
    if (userId != (s is AuthSignedIn ? s.userId : _lastUserId)) return;
    if (s is AuthSignedIn) emit(const AuthState.local());
    _gone.add(userId);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    deleteCalls++;
    await deleteGate?.future;
    final r = deleteResult;
    if (r is Ok<void>) emit(const AuthState.local());
    return r;
  }
}
