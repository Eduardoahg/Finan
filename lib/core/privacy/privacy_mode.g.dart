// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'privacy_mode.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// When true, every amount rendered through `AmountText` is masked.
/// Remembered on this device.

@ProviderFor(PrivacyMode)
final privacyModeProvider = PrivacyModeProvider._();

/// When true, every amount rendered through `AmountText` is masked.
/// Remembered on this device.
final class PrivacyModeProvider extends $NotifierProvider<PrivacyMode, bool> {
  /// When true, every amount rendered through `AmountText` is masked.
  /// Remembered on this device.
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

String _$privacyModeHash() => r'2f42d0ba8f142bb67eb5281b1582d6f354ff2e2c';

/// When true, every amount rendered through `AmountText` is masked.
/// Remembered on this device.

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
