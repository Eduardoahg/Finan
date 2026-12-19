import 'dart:async';

import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthException, AuthRetryableFetchException;

/// What the server answers about a user that was deleted.
const userNotFound = AuthApiException(
  'User from sub claim in JWT does not exist',
  statusCode: '403',
  code: 'user_not_found',
);

/// In-memory [AuthGateway] with the session behaviour of the real SDK.
class FakeAuthGateway implements AuthGateway {
  final _users = StreamController<({String email, String userId})?>.broadcast();
  ({String email, String userId})? _current;
  ({String email, String userId})? initialUser;
  bool? lastCreateUser;
  Object? sendError;
  Object? verifyError;
  Object? deleteError;
  Object? signOutError;

  /// Answer of the server to [checkUser]; null: the user exists.
  Object? checkError;
  Completer<void>? checkGate;
  Completer<void>? signOutLocalGate;
  final checks = <String>[];

  /// User of the session held now or dropped by a refused refresh.
  String? _lastUserId;
  final calls = <String>[];

  @override
  ({String email, String userId})? get currentUser => initialUser ?? _current;

  @override
  Stream<({String email, String userId})?> watchUser() async* {
    yield _current;
    yield* _users.stream;
  }

  void setUser(({String email, String userId})? u) {
    if (u != null) _lastUserId = u.userId;
    _current = u;
    _users.add(u);
  }

  @override
  Future<void> sendOtp(String email, {required bool createUser}) async {
    calls.add('send:$email');
    lastCreateUser = createUser;
    if (sendError != null) throw sendError!;
  }

  @override
  Future<void> verifyOtp(String email, String token) async {
    calls.add('verify:$email:$token');
    if (verifyError != null) throw verifyError!;
    setUser((email: email, userId: 'u1'));
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _lastUserId = null;
    setUser(null);
    if (signOutError != null) throw signOutError!;
  }

  @override
  Future<void> callDeleteMyAccount() async {
    calls.add('rpc');
    if (deleteError != null) throw deleteError!;
  }

  @override
  Future<void> signOutLocal() async {
    calls.add('signOutLocal');
    _lastUserId = null;
    // Like the SDK: the session is dropped first, then the server is told.
    setUser(null);
    await signOutLocalGate?.future;
  }

  @override
  Future<void> checkUser(String userId) async {
    if (_lastUserId != userId) return;
    checks.add(userId);
    await checkGate?.future;
    if (checkError != null) throw checkError!;
  }

  /// A session refresh answered with [e], as gotrue's `_doRefresh` does it: a
  /// refusal drops the session and emits null BEFORE throwing, and never
  /// reaches the stream as an error; only a transient failure does, keeping
  /// the session.
  Never failRefresh(AuthException e) {
    if (e is AuthRetryableFetchException) {
      _users.addError(e);
    } else {
      setUser(null);
    }
    throw e;
  }

  void emitError(Object e) => _users.addError(e);
}
