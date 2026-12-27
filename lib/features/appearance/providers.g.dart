// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Look found on this device when the app started. Overridden in
/// `bootstrap`, so the first frame already has it.

@ProviderFor(initialAppearance)
final initialAppearanceProvider = InitialAppearanceProvider._();

/// Look found on this device when the app started. Overridden in
/// `bootstrap`, so the first frame already has it.

final class InitialAppearanceProvider
    extends $FunctionalProvider<Appearance, Appearance, Appearance>
    with $Provider<Appearance> {
  /// Look found on this device when the app started. Overridden in
  /// `bootstrap`, so the first frame already has it.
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
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Appearance>(value),
    );
  }
}

String _$initialAppearanceHash() => r'e18bf8937233d251960b5d58428f0e40536853be';

@ProviderFor(appearanceStore)
final appearanceStoreProvider = AppearanceStoreProvider._();

final class AppearanceStoreProvider
    extends
        $FunctionalProvider<AppearanceStore, AppearanceStore, AppearanceStore>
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

/// Look saved in the account; null while it has none or is still loading.

@ProviderFor(savedAppearance)
final savedAppearanceProvider = SavedAppearanceProvider._();

/// Look saved in the account; null while it has none or is still loading.

final class SavedAppearanceProvider
    extends $FunctionalProvider<Appearance?, Appearance?, Appearance?>
    with $Provider<Appearance?> {
  /// Look saved in the account; null while it has none or is still loading.
  SavedAppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedAppearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedAppearanceHash();

  @$internal
  @override
  $ProviderElement<Appearance?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Appearance? create(Ref ref) {
    return savedAppearance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Appearance? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Appearance?>(value),
    );
  }
}

String _$savedAppearanceHash() => r'd4b08f411d9a1df1bdd8dfd0fe7aa4d95a00fabe';

/// Look on screen: the one in the settings of the account, which syncs. While
/// the account has none, the one this device had stays, and it is not saved
/// to the account until the user changes something.

@ProviderFor(AppearanceSettings)
final appearanceSettingsProvider = AppearanceSettingsProvider._();

/// Look on screen: the one in the settings of the account, which syncs. While
/// the account has none, the one this device had stays, and it is not saved
/// to the account until the user changes something.
final class AppearanceSettingsProvider
    extends $NotifierProvider<AppearanceSettings, Appearance> {
  /// Look on screen: the one in the settings of the account, which syncs. While
  /// the account has none, the one this device had stays, and it is not saved
  /// to the account until the user changes something.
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
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Appearance>(value),
    );
  }
}

String _$appearanceSettingsHash() =>
    r'383c1f8592080af5807a8fc1346ba307bfe67994';

/// Look on screen: the one in the settings of the account, which syncs. While
/// the account has none, the one this device had stays, and it is not saved
/// to the account until the user changes something.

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
