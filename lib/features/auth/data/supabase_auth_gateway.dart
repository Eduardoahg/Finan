import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_gateway.dart';

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  /// Access token of the session held now, or of the one the client dropped
  /// by itself (a refused refresh), for [checkUser]. Only in memory.
  ({String userId, String accessToken})? _lastSession;

  ({String email, String userId})? _observe(Session? s) {
    if (s != null) _lastSession = (userId: s.user.id, accessToken: s.accessToken);
    return _userOf(s);
  }

  ({String email, String userId})? _userOf(Session? s) {
    final u = s?.user;
    if (u == null) return null;
    return (email: u.email ?? '', userId: u.id);
  }

  @override
  ({String email, String userId})? get currentUser => _userOf(_auth.currentSession);

  @override
  Stream<({String email, String userId})?> watchUser() async* {
    yield _observe(_auth.currentSession);
    // `yield*` forwards the error events of failed refreshes and goes on;
    // an `await for` would end at the first one.
    yield* _auth.onAuthStateChange.map((change) => _observe(change.session));
  }

  @override
  Future<void> checkUser(String userId) async {
    final last = _lastSession;
    if (last == null || last.userId != userId) return;
    await guardNetwork(() => _auth.getUser(last.accessToken));
  }

  @override
  Future<void> sendOtp(String email, {required bool createUser}) =>
      guardNetwork(() => _auth.signInWithOtp(email: email, shouldCreateUser: createUser));

  @override
  Future<void> verifyOtp(String email, String token) =>
      guardNetwork(() => _auth.verifyOTP(email: email, token: token, type: OtpType.email));

  @override
  Future<void> signOut() {
    _lastSession = null;
    return guardNetwork(() => _auth.signOut());
  }

  @override
  Future<void> signOutLocal() {
    _lastSession = null;
    return guardNetwork(() => _auth.signOut(scope: SignOutScope.local));
  }

  @override
  Future<void> callDeleteMyAccount() => guardNetwork(() async {
    await _client.rpc<void>('delete_my_account');
  });
}
