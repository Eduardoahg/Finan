// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(receiptCamera)
final receiptCameraProvider = ReceiptCameraProvider._();

final class ReceiptCameraProvider
    extends $FunctionalProvider<ReceiptCamera, ReceiptCamera, ReceiptCamera>
    with $Provider<ReceiptCamera> {
  ReceiptCameraProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'receiptCameraProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$receiptCameraHash();

  @$internal
  @override
  $ProviderElement<ReceiptCamera> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReceiptCamera create(Ref ref) {
    return receiptCamera(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReceiptCamera value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReceiptCamera>(value),
    );
  }
}

String _$receiptCameraHash() => r'cd65b58cb7d8d5ff90cbc0e9c1c30470127ccde3';
