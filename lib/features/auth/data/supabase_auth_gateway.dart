import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_gateway.dart';

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  ({String email, String userId})? _userOf(Session? s) {
    final u = s?.user;
    if (u == null) return null;
    return (email: u.email ?? '', userId: u.id);
  }

  @override
  ({String email, String userId})? get currentUser => _userOf(_auth.currentSession);

  @override
  Stream<({String email, String userId})?> watchUser() async* {
    yield _userOf(_auth.currentSession);
    await for (final change in _auth.onAuthStateChange) {
      yield _userOf(change.session);
    }
  }

  @override
  Future<void> sendOtp(String email, {required bool createUser}) =>
      guardNetwork(() => _auth.signInWithOtp(email: email, shouldCreateUser: createUser));

  @override
  Future<void> verifyOtp(String email, String token) =>
      guardNetwork(() => _auth.verifyOTP(email: email, token: token, type: OtpType.email));

  @override
  Future<void> signOut() => guardNetwork(() => _auth.signOut());

  @override
  Future<void> signOutLocal() => guardNetwork(() => _auth.signOut(scope: SignOutScope.local));

  @override
  Future<void> callDeleteMyAccount() => guardNetwork(() async {
    await _client.rpc<void>('delete_my_account');
  });
}
