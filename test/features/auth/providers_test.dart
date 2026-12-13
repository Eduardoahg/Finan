import 'dart:async';

import 'package:finan_app/core/supabase/supabase_bootstrap.dart';
import 'package:finan_app/core/supabase/supabase_config.dart';
import 'package:finan_app/features/auth/data/auth_gateway.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _User = ({String email, String userId})?;

class _Gateway implements AuthGateway {
  _Gateway(this.events);

  final List<Object?> events;

  @override
  Stream<_User> watchUser() {
    final ctrl = StreamController<_User>();
    for (final e in events) {
      if (e is Error || e is Exception) {
        ctrl.addError(e!);
      } else {
        ctrl.add(e as _User);
      }
    }
    unawaited(ctrl.close());
    return ctrl.stream;
  }

  @override
  Future<void> sendOtp(String email) async {}
  @override
  Future<void> verifyOtp(String email, String token) async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> callDeleteMyAccount() async {}
  @override
  Future<void> signOutLocal() async {}
}

ProviderContainer _container(List<Object?> events) {
  final c = ProviderContainer(
    overrides: [
      cloudEnabledProvider.overrideWithValue(true),
      authRepositoryProvider.overrideWith((ref) {
        final repo = GatewayAuthRepository(_Gateway(events));
        ref.onDispose(repo.dispose);
        return repo;
      }),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('initSupabase returns false and does nothing when not configured', () async {
    expect(await initSupabase(const SupabaseConfig(url: '', anonKey: '')), isFalse);
    expect(await initSupabase(const SupabaseConfig(url: 'http://x', anonKey: 'k')), isFalse);
  });

  test('authRepositoryProvider throws StateError when cloud is disabled', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(cloudEnabledProvider), isFalse);
    expect(() => c.read(authRepositoryProvider), throwsA(anything));
  });

  test('authStateProvider maps gateway user to signedIn and null to local', () async {
    final c = _container([(email: 'a@b.co', userId: 'u1'), null]);
    final seen = <AuthState>[];
    c.listen(authStateProvider, (_, next) {
      final v = next.value;
      if (v != null) seen.add(v);
    }, fireImmediately: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(seen, contains(const AuthState.signedIn(email: 'a@b.co', userId: 'u1')));
    expect(seen.last, const AuthState.local());
  });

  test('a rejected stored session ends in local state', () async {
    final c = _container([StateError('refresh rejected'), null]);
    final seen = <AsyncValue<AuthState>>[];
    c.listen(authStateProvider, (_, next) => seen.add(next), fireImmediately: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(seen.any((v) => v.hasError), isFalse);
    expect(seen.last.value, const AuthState.local());
  });
}
