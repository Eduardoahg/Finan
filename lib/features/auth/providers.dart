import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/supabase/supabase_config.dart';
import 'data/gateway_auth_repository.dart';
import 'data/supabase_auth_gateway.dart';
import 'domain/auth_repository.dart';
import 'domain/auth_state.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
SupabaseConfig supabaseConfig(Ref ref) => SupabaseConfig.fromEnvironment;

/// Whether Supabase was initialized. Overridden in `bootstrap` with the
/// result of `initSupabase`.
@Riverpod(keepAlive: true)
bool cloudEnabled(Ref ref) => false;

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) {
    throw StateError('Cloud is disabled: no auth repository');
  }
  final repo = GatewayAuthRepository(SupabaseAuthGateway(Supabase.instance.client));
  ref.onDispose(repo.dispose);
  return repo;
}

@Riverpod(keepAlive: true)
Stream<AuthState> authState(Ref ref) => ref.watch(authRepositoryProvider).watchState();
