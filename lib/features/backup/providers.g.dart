// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(jsonBackupService)
final jsonBackupServiceProvider = JsonBackupServiceProvider._();

final class JsonBackupServiceProvider
    extends
        $FunctionalProvider<
          JsonBackupService,
          JsonBackupService,
          JsonBackupService
        >
    with $Provider<JsonBackupService> {
  JsonBackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'jsonBackupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$jsonBackupServiceHash();

  @$internal
  @override
  $ProviderElement<JsonBackupService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  JsonBackupService create(Ref ref) {
    return jsonBackupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JsonBackupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<JsonBackupService>(value),
    );
  }
}

String _$jsonBackupServiceHash() => r'eb83bfa367cd285a1b8b038f69959f874b77ed27';

@ProviderFor(backupCipher)
final backupCipherProvider = BackupCipherProvider._();

final class BackupCipherProvider
    extends $FunctionalProvider<BackupCipher, BackupCipher, BackupCipher>
    with $Provider<BackupCipher> {
  BackupCipherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupCipherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupCipherHash();

  @$internal
  @override
  $ProviderElement<BackupCipher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupCipher create(Ref ref) {
    return backupCipher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupCipher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupCipher>(value),
    );
  }
}

String _$backupCipherHash() => r'109b0bfccf4409c60000b5a06e9958d5436212ac';

@ProviderFor(csvService)
final csvServiceProvider = CsvServiceProvider._();

final class CsvServiceProvider
    extends $FunctionalProvider<CsvService, CsvService, CsvService>
    with $Provider<CsvService> {
  CsvServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'csvServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$csvServiceHash();

  @$internal
  @override
  $ProviderElement<CsvService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CsvService create(Ref ref) {
    return csvService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CsvService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CsvService>(value),
    );
  }
}

String _$csvServiceHash() => r'a069c32cf8ccbb219356e562c14e84eeea42c2c0';
