// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'file_io.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(fileIo)
final fileIoProvider = FileIoProvider._();

final class FileIoProvider extends $FunctionalProvider<FileIo, FileIo, FileIo>
    with $Provider<FileIo> {
  FileIoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileIoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileIoHash();

  @$internal
  @override
  $ProviderElement<FileIo> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FileIo create(Ref ref) {
    return fileIo(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FileIo value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FileIo>(value),
    );
  }
}

String _$fileIoHash() => r'0b76f989d8f2054d261d506e06404582c9657c53';
