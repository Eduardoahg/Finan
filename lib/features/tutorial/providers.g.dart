// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tutorialStore)
final tutorialStoreProvider = TutorialStoreProvider._();

final class TutorialStoreProvider
    extends $FunctionalProvider<TutorialStore, TutorialStore, TutorialStore>
    with $Provider<TutorialStore> {
  TutorialStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tutorialStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tutorialStoreHash();

  @$internal
  @override
  $ProviderElement<TutorialStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TutorialStore create(Ref ref) {
    return tutorialStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TutorialStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TutorialStore>(value),
    );
  }
}

String _$tutorialStoreHash() => r'07ab7ee79ed013ecd9b52124da6d27f4b93b48c7';

/// Step on screen; null while the tutorial is closed.

@ProviderFor(Tutorial)
final tutorialProvider = TutorialProvider._();

/// Step on screen; null while the tutorial is closed.
final class TutorialProvider extends $NotifierProvider<Tutorial, TutorialStep?> {
  /// Step on screen; null while the tutorial is closed.
  TutorialProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tutorialProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tutorialHash();

  @$internal
  @override
  Tutorial create() => Tutorial();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TutorialStep? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TutorialStep?>(value),
    );
  }
}

String _$tutorialHash() => r'f5e9f40aae987468c62d8871910ce30ac6616897';

/// Step on screen; null while the tutorial is closed.

abstract class _$Tutorial extends $Notifier<TutorialStep?> {
  TutorialStep? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TutorialStep?, TutorialStep?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TutorialStep?, TutorialStep?>,
              TutorialStep?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
