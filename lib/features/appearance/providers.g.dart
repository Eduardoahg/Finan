// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Look found when the app started. Overridden in `bootstrap`, so the first
/// frame already has it.

@ProviderFor(initialAppearance)
final initialAppearanceProvider = InitialAppearanceProvider._();

/// Look found when the app started. Overridden in `bootstrap`, so the first
/// frame already has it.

final class InitialAppearanceProvider
    extends $FunctionalProvider<Appearance, Appearance, Appearance>
    with $Provider<Appearance> {
  /// Look found when the app started. Overridden in `bootstrap`, so the first
  /// frame already has it.
  InitialAppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialAppearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialAppearanceHash();

  @$internal
  @override
  $ProviderElement<Appearance> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Appearance create(Ref ref) {
    return initialAppearance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Appearance value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Appearance>(value));
  }
}

String _$initialAppearanceHash() => r'e18bf8937233d251960b5d58428f0e40536853be';

@ProviderFor(appearanceStore)
final appearanceStoreProvider = AppearanceStoreProvider._();

final class AppearanceStoreProvider
    extends $FunctionalProvider<AppearanceStore, AppearanceStore, AppearanceStore>
    with $Provider<AppearanceStore> {
  AppearanceStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceStoreHash();

  @$internal
  @override
  $ProviderElement<AppearanceStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppearanceStore create(Ref ref) {
    return appearanceStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceStore>(value),
    );
  }
}

String _$appearanceStoreHash() => r'b057fd599999ef71789a352adfbb800044b0f18b';

@ProviderFor(AppearanceSettings)
final appearanceSettingsProvider = AppearanceSettingsProvider._();

final class AppearanceSettingsProvider extends $NotifierProvider<AppearanceSettings, Appearance> {
  AppearanceSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceSettingsHash();

  @$internal
  @override
  AppearanceSettings create() => AppearanceSettings();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Appearance value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Appearance>(value));
  }
}

String _$appearanceSettingsHash() => r'fccd6c44e976352b575f53a39c92e2d713a3d267';

abstract class _$AppearanceSettings extends $Notifier<Appearance> {
  Appearance build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Appearance, Appearance>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Appearance, Appearance>,
              Appearance,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
