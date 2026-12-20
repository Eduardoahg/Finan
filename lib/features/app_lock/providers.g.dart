// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Lock found when the app started. Overridden in `bootstrap`, so the first
/// frame already knows whether to ask for the PIN.

@ProviderFor(initialLock)
final initialLockProvider = InitialLockProvider._();

/// Lock found when the app started. Overridden in `bootstrap`, so the first
/// frame already knows whether to ask for the PIN.

final class InitialLockProvider
    extends $FunctionalProvider<StoredLock, StoredLock, StoredLock>
    with $Provider<StoredLock> {
  /// Lock found when the app started. Overridden in `bootstrap`, so the first
  /// frame already knows whether to ask for the PIN.
  InitialLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialLockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialLockHash();

  @$internal
  @override
  $ProviderElement<StoredLock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoredLock create(Ref ref) {
    return initialLock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoredLock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoredLock>(value),
    );
  }
}

String _$initialLockHash() => r'c2a6f254c32d2e9a104e14b5143d20fb3ab920f7';

@ProviderFor(lockStore)
final lockStoreProvider = LockStoreProvider._();

final class LockStoreProvider
    extends $FunctionalProvider<LockStore, LockStore, LockStore>
    with $Provider<LockStore> {
  LockStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lockStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lockStoreHash();

  @$internal
  @override
  $ProviderElement<LockStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LockStore create(Ref ref) {
    return lockStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LockStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LockStore>(value),
    );
  }
}

String _$lockStoreHash() => r'93b0ec48b52dad1c95ccdc9b39913a782a5b648c';

@ProviderFor(pinHasher)
final pinHasherProvider = PinHasherProvider._();

final class PinHasherProvider
    extends $FunctionalProvider<PinHasher, PinHasher, PinHasher>
    with $Provider<PinHasher> {
  PinHasherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinHasherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinHasherHash();

  @$internal
  @override
  $ProviderElement<PinHasher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PinHasher create(Ref ref) {
    return pinHasher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PinHasher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PinHasher>(value),
    );
  }
}

String _$pinHasherHash() => r'b0715f2e7cca59cacf63649f16afee5dd6e18cf7';

@ProviderFor(biometricAuth)
final biometricAuthProvider = BiometricAuthProvider._();

final class BiometricAuthProvider
    extends $FunctionalProvider<BiometricAuth, BiometricAuth, BiometricAuth>
    with $Provider<BiometricAuth> {
  BiometricAuthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricAuthProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricAuthHash();

  @$internal
  @override
  $ProviderElement<BiometricAuth> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BiometricAuth create(Ref ref) {
    return biometricAuth(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricAuth value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricAuth>(value),
    );
  }
}

String _$biometricAuthHash() => r'99041038f07efa15d22ea11f2beb9f2ac4efdada';

/// Read again each time the security page opens: the user may have enrolled a
/// fingerprint meanwhile.

@ProviderFor(biometricsAvailable)
final biometricsAvailableProvider = BiometricsAvailableProvider._();

/// Read again each time the security page opens: the user may have enrolled a
/// fingerprint meanwhile.

final class BiometricsAvailableProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Read again each time the security page opens: the user may have enrolled a
  /// fingerprint meanwhile.
  BiometricsAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricsAvailableProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricsAvailableHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return biometricsAvailable(ref);
  }
}

String _$biometricsAvailableHash() =>
    r'9432bdd97a7208372305cb64230f602af4be57a7';

/// Signed-in account, read synchronously: `authStateProvider` has no value
/// yet in the first frame, and the app must not show through it.

@ProviderFor(lockAccountId)
final lockAccountIdProvider = LockAccountIdProvider._();

/// Signed-in account, read synchronously: `authStateProvider` has no value
/// yet in the first frame, and the app must not show through it.

final class LockAccountIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Signed-in account, read synchronously: `authStateProvider` has no value
  /// yet in the first frame, and the app must not show through it.
  LockAccountIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lockAccountIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lockAccountIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return lockAccountId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$lockAccountIdHash() => r'39c4cffb4f8dc0cd17a959c0eb81c59fcde918b1';

/// Whether the app must be covered now. With cloud and nobody signed in the
/// welcome page is the gate, so the lock waits for its account to come back.

@ProviderFor(isAppLocked)
final isAppLockedProvider = IsAppLockedProvider._();

/// Whether the app must be covered now. With cloud and nobody signed in the
/// welcome page is the gate, so the lock waits for its account to come back.

final class IsAppLockedProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the app must be covered now. With cloud and nobody signed in the
  /// welcome page is the gate, so the lock waits for its account to come back.
  IsAppLockedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isAppLockedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isAppLockedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isAppLocked(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isAppLockedHash() => r'58da25ea7632bc365c5b2bca29c6b0b0e54cb02d';

/// Owns the lock of this device: the stored record and whether it is closed.

@ProviderFor(AppLock)
final appLockProvider = AppLockProvider._();

/// Owns the lock of this device: the stored record and whether it is closed.
final class AppLockProvider extends $NotifierProvider<AppLock, AppLockState> {
  /// Owns the lock of this device: the stored record and whether it is closed.
  AppLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockHash();

  @$internal
  @override
  AppLock create() => AppLock();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockState>(value),
    );
  }
}

String _$appLockHash() => r'a189f09a910628bdb8cf0afd522fce5d7dabe927';

/// Owns the lock of this device: the stored record and whether it is closed.

abstract class _$AppLock extends $Notifier<AppLockState> {
  AppLockState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppLockState, AppLockState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppLockState, AppLockState>,
              AppLockState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
