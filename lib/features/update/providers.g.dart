// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(updateRepository)
final updateRepositoryProvider = UpdateRepositoryProvider._();

final class UpdateRepositoryProvider
    extends
        $FunctionalProvider<
          UpdateRepository,
          UpdateRepository,
          UpdateRepository
        >
    with $Provider<UpdateRepository> {
  UpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateRepositoryHash();

  @$internal
  @override
  $ProviderElement<UpdateRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UpdateRepository create(Ref ref) {
    return updateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateRepository>(value),
    );
  }
}

String _$updateRepositoryHash() => r'b209d3c9d8859269e3768a4cf41c7dcfea0eddd6';

@ProviderFor(updateSnoozeStore)
final updateSnoozeStoreProvider = UpdateSnoozeStoreProvider._();

final class UpdateSnoozeStoreProvider
    extends
        $FunctionalProvider<
          UpdateSnoozeStore,
          UpdateSnoozeStore,
          UpdateSnoozeStore
        >
    with $Provider<UpdateSnoozeStore> {
  UpdateSnoozeStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateSnoozeStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateSnoozeStoreHash();

  @$internal
  @override
  $ProviderElement<UpdateSnoozeStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpdateSnoozeStore create(Ref ref) {
    return updateSnoozeStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateSnoozeStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateSnoozeStore>(value),
    );
  }
}

String _$updateSnoozeStoreHash() => r'a877f602d6d0a055607f2384a1c9efe2187d769e';

/// Whether the app looks for updates by itself: only builds people install.

@ProviderFor(autoUpdateCheck)
final autoUpdateCheckProvider = AutoUpdateCheckProvider._();

/// Whether the app looks for updates by itself: only builds people install.

final class AutoUpdateCheckProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the app looks for updates by itself: only builds people install.
  AutoUpdateCheckProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoUpdateCheckProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoUpdateCheckHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return autoUpdateCheck(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$autoUpdateCheckHash() => r'856f4f1cb44c3868379d10c900c4694c2f324069';
