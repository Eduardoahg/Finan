// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// User id of the signed-in account; `null` when signed out or cloud is off.

@ProviderFor(sessionUserId)
final sessionUserIdProvider = SessionUserIdProvider._();

/// User id of the signed-in account; `null` when signed out or cloud is off.

final class SessionUserIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// User id of the signed-in account; `null` when signed out or cloud is off.
  SessionUserIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionUserIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionUserIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return sessionUserId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$sessionUserIdHash() => r'088e7534c527417a082c9b59a274af934947bce3';

@ProviderFor(databaseOpener)
final databaseOpenerProvider = DatabaseOpenerProvider._();

final class DatabaseOpenerProvider
    extends $FunctionalProvider<DatabaseOpener, DatabaseOpener, DatabaseOpener>
    with $Provider<DatabaseOpener> {
  DatabaseOpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'databaseOpenerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$databaseOpenerHash();

  @$internal
  @override
  $ProviderElement<DatabaseOpener> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DatabaseOpener create(Ref ref) {
    return databaseOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DatabaseOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DatabaseOpener>(value),
    );
  }
}

String _$databaseOpenerHash() => r'9f0ee4d3eef36efb9c3e8912806f276b3bf2ab47';

/// Inspects and deletes account databases on this device.

@ProviderFor(localDatabaseStore)
final localDatabaseStoreProvider = LocalDatabaseStoreProvider._();

/// Inspects and deletes account databases on this device.

final class LocalDatabaseStoreProvider
    extends
        $FunctionalProvider<
          LocalDatabaseStore,
          LocalDatabaseStore,
          LocalDatabaseStore
        >
    with $Provider<LocalDatabaseStore> {
  /// Inspects and deletes account databases on this device.
  LocalDatabaseStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localDatabaseStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localDatabaseStoreHash();

  @$internal
  @override
  $ProviderElement<LocalDatabaseStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalDatabaseStore create(Ref ref) {
    return localDatabaseStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalDatabaseStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalDatabaseStore>(value),
    );
  }
}

String _$localDatabaseStoreHash() =>
    r'99320abc4b7868d4d3c63b835c8c46354fcf2f51';

/// Account databases currently open, so they can be closed before deletion.

@ProviderFor(openDatabases)
final openDatabasesProvider = OpenDatabasesProvider._();

/// Account databases currently open, so they can be closed before deletion.

final class OpenDatabasesProvider
    extends $FunctionalProvider<OpenDatabases, OpenDatabases, OpenDatabases>
    with $Provider<OpenDatabases> {
  /// Account databases currently open, so they can be closed before deletion.
  OpenDatabasesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openDatabasesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openDatabasesHash();

  @$internal
  @override
  $ProviderElement<OpenDatabases> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OpenDatabases create(Ref ref) {
    return openDatabases(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OpenDatabases value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OpenDatabases>(value),
    );
  }
}

String _$openDatabasesHash() => r'fe6275423c7db2dfd9d3a133b9da42bcdf69a9c6';

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'0660d2f7c2c9c37eaa266a8ecd3f5aff0ed893e1';
