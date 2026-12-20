// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_privacy.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Choices found when the app started. Overridden in `bootstrap`.

@ProviderFor(initialPrivacy)
final initialPrivacyProvider = InitialPrivacyProvider._();

/// Choices found when the app started. Overridden in `bootstrap`.

final class InitialPrivacyProvider
    extends
        $FunctionalProvider<
          Set<PrivacyFlag>,
          Set<PrivacyFlag>,
          Set<PrivacyFlag>
        >
    with $Provider<Set<PrivacyFlag>> {
  /// Choices found when the app started. Overridden in `bootstrap`.
  InitialPrivacyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialPrivacyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialPrivacyHash();

  @$internal
  @override
  $ProviderElement<Set<PrivacyFlag>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<PrivacyFlag> create(Ref ref) {
    return initialPrivacy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<PrivacyFlag> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<PrivacyFlag>>(value),
    );
  }
}

String _$initialPrivacyHash() => r'c2ee7c5261395a91cb095fa087d1060ea719d5db';

@ProviderFor(devicePrivacyStore)
final devicePrivacyStoreProvider = DevicePrivacyStoreProvider._();

final class DevicePrivacyStoreProvider
    extends
        $FunctionalProvider<
          DevicePrivacyStore,
          DevicePrivacyStore,
          DevicePrivacyStore
        >
    with $Provider<DevicePrivacyStore> {
  DevicePrivacyStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'devicePrivacyStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$devicePrivacyStoreHash();

  @$internal
  @override
  $ProviderElement<DevicePrivacyStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DevicePrivacyStore create(Ref ref) {
    return devicePrivacyStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DevicePrivacyStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DevicePrivacyStore>(value),
    );
  }
}

String _$devicePrivacyStoreHash() =>
    r'b1b2caf91f7304499c3c2dd8e72a02754c684298';

@ProviderFor(canBlockScreenshots)
final canBlockScreenshotsProvider = CanBlockScreenshotsProvider._();

final class CanBlockScreenshotsProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  CanBlockScreenshotsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'canBlockScreenshotsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$canBlockScreenshotsHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return canBlockScreenshots(ref);
  }
}

String _$canBlockScreenshotsHash() =>
    r'56b078ec4b61bc21f8e3dbdff7ad34b6f64bd304';

@ProviderFor(BlockScreenshots)
final blockScreenshotsProvider = BlockScreenshotsProvider._();

final class BlockScreenshotsProvider
    extends $NotifierProvider<BlockScreenshots, bool> {
  BlockScreenshotsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'blockScreenshotsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$blockScreenshotsHash();

  @$internal
  @override
  BlockScreenshots create() => BlockScreenshots();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$blockScreenshotsHash() => r'122d3b749df82d16384b6e93f5b09c5abc4cd366';

abstract class _$BlockScreenshots extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
