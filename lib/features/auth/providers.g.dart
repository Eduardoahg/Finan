// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(supabaseConfig)
final supabaseConfigProvider = SupabaseConfigProvider._();

final class SupabaseConfigProvider
    extends $FunctionalProvider<SupabaseConfig, SupabaseConfig, SupabaseConfig>
    with $Provider<SupabaseConfig> {
  SupabaseConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supabaseConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supabaseConfigHash();

  @$internal
  @override
  $ProviderElement<SupabaseConfig> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SupabaseConfig create(Ref ref) {
    return supabaseConfig(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupabaseConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupabaseConfig>(value),
    );
  }
}

String _$supabaseConfigHash() => r'043078ebfeb72af889494852b0a3d62b309f9bd1';

/// Whether Supabase was initialized. Overridden in `bootstrap` with the
/// result of `initSupabase`.

@ProviderFor(cloudEnabled)
final cloudEnabledProvider = CloudEnabledProvider._();

/// Whether Supabase was initialized. Overridden in `bootstrap` with the
/// result of `initSupabase`.

final class CloudEnabledProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Supabase was initialized. Overridden in `bootstrap` with the
  /// result of `initSupabase`.
  CloudEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return cloudEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$cloudEnabledHash() => r'8e520b67031a5ae285eeb7866358a321279e0e72';

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'96bf0f343677f6d7f362daf3ecc7099b2bb6470b';

@ProviderFor(authState)
final authStateProvider = AuthStateProvider._();

final class AuthStateProvider
    extends
        $FunctionalProvider<AsyncValue<AuthState>, AuthState, Stream<AuthState>>
    with $FutureModifier<AuthState>, $StreamProvider<AuthState> {
  AuthStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authStateHash();

  @$internal
  @override
  $StreamProviderElement<AuthState> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<AuthState> create(Ref ref) {
    return authState(ref);
  }
}

String _$authStateHash() => r'fe9d7e4c47a37bebc18a8d1682ba7a08a6b389e8';

/// Server reachability monitor. `null` when cloud is off (no probes, no
/// timers). Tests override this to inject a fake probe.

@ProviderFor(connectivityMonitor)
final connectivityMonitorProvider = ConnectivityMonitorProvider._();

/// Server reachability monitor. `null` when cloud is off (no probes, no
/// timers). Tests override this to inject a fake probe.

final class ConnectivityMonitorProvider
    extends
        $FunctionalProvider<
          ConnectivityMonitor?,
          ConnectivityMonitor?,
          ConnectivityMonitor?
        >
    with $Provider<ConnectivityMonitor?> {
  /// Server reachability monitor. `null` when cloud is off (no probes, no
  /// timers). Tests override this to inject a fake probe.
  ConnectivityMonitorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'connectivityMonitorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$connectivityMonitorHash();

  @$internal
  @override
  $ProviderElement<ConnectivityMonitor?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ConnectivityMonitor? create(Ref ref) {
    return connectivityMonitor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ConnectivityMonitor? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ConnectivityMonitor?>(value),
    );
  }
}

String _$connectivityMonitorHash() =>
    r'b89a678a9b85f9cb50ebdba7f751ac2e415e79c0';

/// Whether the server is reachable. Always `true` when cloud is off.

@ProviderFor(online)
final onlineProvider = OnlineProvider._();

/// Whether the server is reachable. Always `true` when cloud is off.

final class OnlineProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the server is reachable. Always `true` when cloud is off.
  OnlineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onlineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onlineHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return online(ref);
  }
}

String _$onlineHash() => r'ecc2de6f4580425606a2c19bc1848f789f7bd6b2';
