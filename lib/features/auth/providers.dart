import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/connectivity/connectivity_monitor.dart';
import '../../core/supabase/supabase_config.dart';
import '../../core/supabase/supabase_probe.dart';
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

/// Server reachability monitor. `null` when cloud is off (no probes, no
/// timers). Tests override this to inject a fake probe.
@Riverpod(keepAlive: true)
ConnectivityMonitor? connectivityMonitor(Ref ref) {
  if (!ref.watch(cloudEnabledProvider)) return null;
  final monitor = ConnectivityMonitor(() => probeSupabase(Supabase.instance.client));
  ref.onDispose(monitor.dispose);
  return monitor;
}

/// Whether the server is reachable. Always `true` when cloud is off.
@Riverpod(keepAlive: true)
Stream<bool> online(Ref ref) {
  final monitor = ref.watch(connectivityMonitorProvider);
  if (monitor == null) return Stream<bool>.value(true);
  return monitor.watchOnline();
}
