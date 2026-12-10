// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'privacy_mode.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// When true, every amount rendered through `AmountText` is masked.
/// In-memory for now; persisted with the security settings in Phase 4.

@ProviderFor(PrivacyMode)
final privacyModeProvider = PrivacyModeProvider._();

/// When true, every amount rendered through `AmountText` is masked.
/// In-memory for now; persisted with the security settings in Phase 4.
final class PrivacyModeProvider extends $NotifierProvider<PrivacyMode, bool> {
  /// When true, every amount rendered through `AmountText` is masked.
  /// In-memory for now; persisted with the security settings in Phase 4.
  PrivacyModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'privacyModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$privacyModeHash();

  @$internal
  @override
  PrivacyMode create() => PrivacyMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$privacyModeHash() => r'417b3cf30427154040c45a950252d6f41ec3b4a6';

/// When true, every amount rendered through `AmountText` is masked.
/// In-memory for now; persisted with the security settings in Phase 4.

abstract class _$PrivacyMode extends $Notifier<bool> {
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
