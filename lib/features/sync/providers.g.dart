// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The server side of sync, bound to the signed-in account: its calls fail
/// with `SyncAuthException` as soon as the client's session belongs to
/// anyone else (or to nobody). Tests override it with a fake.

@ProviderFor(syncRemote)
final syncRemoteProvider = SyncRemoteProvider._();

/// The server side of sync, bound to the signed-in account: its calls fail
/// with `SyncAuthException` as soon as the client's session belongs to
/// anyone else (or to nobody). Tests override it with a fake.

final class SyncRemoteProvider
    extends $FunctionalProvider<SyncRemote, SyncRemote, SyncRemote>
    with $Provider<SyncRemote> {
  /// The server side of sync, bound to the signed-in account: its calls fail
  /// with `SyncAuthException` as soon as the client's session belongs to
  /// anyone else (or to nobody). Tests override it with a fake.
  SyncRemoteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncRemoteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncRemoteHash();

  @$internal
  @override
  $ProviderElement<SyncRemote> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncRemote create(Ref ref) {
    return syncRemote(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncRemote value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncRemote>(value),
    );
  }
}

String _$syncRemoteHash() => r'3376f371d1827e8b32302a1f9eff568652e30994';

/// Per-device marks kept outside the databases (who adopted `finan`).

@ProviderFor(deviceRegistry)
final deviceRegistryProvider = DeviceRegistryProvider._();

/// Per-device marks kept outside the databases (who adopted `finan`).

final class DeviceRegistryProvider
    extends $FunctionalProvider<DeviceRegistry, DeviceRegistry, DeviceRegistry>
    with $Provider<DeviceRegistry> {
  /// Per-device marks kept outside the databases (who adopted `finan`).
  DeviceRegistryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceRegistryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceRegistryHash();

  @$internal
  @override
  $ProviderElement<DeviceRegistry> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceRegistry create(Ref ref) {
    return deviceRegistry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceRegistry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceRegistry>(value),
    );
  }
}

String _$deviceRegistryHash() => r'c522e67d07916bdee1e4ad595492d02660a3467f';

@ProviderFor(accountDatabaseBootstrap)
final accountDatabaseBootstrapProvider = AccountDatabaseBootstrapProvider._();

final class AccountDatabaseBootstrapProvider
    extends
        $FunctionalProvider<
          AccountDatabaseBootstrap,
          AccountDatabaseBootstrap,
          AccountDatabaseBootstrap
        >
    with $Provider<AccountDatabaseBootstrap> {
  AccountDatabaseBootstrapProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountDatabaseBootstrapProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountDatabaseBootstrapHash();

  @$internal
  @override
  $ProviderElement<AccountDatabaseBootstrap> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountDatabaseBootstrap create(Ref ref) {
    return accountDatabaseBootstrap(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountDatabaseBootstrap value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountDatabaseBootstrap>(value),
    );
  }
}

String _$accountDatabaseBootstrapHash() =>
    r'32dd7738ebb98050f04f30aa4ffbccfaa55ebef7';

/// Preparation of the local database of account [userId] (spec §5.2). Kept
/// alive by the account database and the router while that account is
/// signed in, and run again on the next sign-in, since the database may have
/// been deleted meanwhile. Never fails: errors are [SetupFailed].
///
/// Reads (not watches) the bootstrap: it is rebuilt when the session
/// changes, and that must not restart a setup that is under way; a setup for
/// an account that is no longer signed in is left to fail on the bound
/// remote.

@ProviderFor(accountSetup)
final accountSetupProvider = AccountSetupFamily._();

/// Preparation of the local database of account [userId] (spec §5.2). Kept
/// alive by the account database and the router while that account is
/// signed in, and run again on the next sign-in, since the database may have
/// been deleted meanwhile. Never fails: errors are [SetupFailed].
///
/// Reads (not watches) the bootstrap: it is rebuilt when the session
/// changes, and that must not restart a setup that is under way; a setup for
/// an account that is no longer signed in is left to fail on the bound
/// remote.

final class AccountSetupProvider
    extends
        $FunctionalProvider<
          AsyncValue<SetupOutcome>,
          SetupOutcome,
          FutureOr<SetupOutcome>
        >
    with $FutureModifier<SetupOutcome>, $FutureProvider<SetupOutcome> {
  /// Preparation of the local database of account [userId] (spec §5.2). Kept
  /// alive by the account database and the router while that account is
  /// signed in, and run again on the next sign-in, since the database may have
  /// been deleted meanwhile. Never fails: errors are [SetupFailed].
  ///
  /// Reads (not watches) the bootstrap: it is rebuilt when the session
  /// changes, and that must not restart a setup that is under way; a setup for
  /// an account that is no longer signed in is left to fail on the bound
  /// remote.
  AccountSetupProvider._({
    required AccountSetupFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'accountSetupProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountSetupHash();

  @override
  String toString() {
    return r'accountSetupProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SetupOutcome> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SetupOutcome> create(Ref ref) {
    final argument = this.argument as String;
    return accountSetup(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AccountSetupProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountSetupHash() => r'bec890bab0c2605c9e200f8766f50759f9c99cc7';

/// Preparation of the local database of account [userId] (spec §5.2). Kept
/// alive by the account database and the router while that account is
/// signed in, and run again on the next sign-in, since the database may have
/// been deleted meanwhile. Never fails: errors are [SetupFailed].
///
/// Reads (not watches) the bootstrap: it is rebuilt when the session
/// changes, and that must not restart a setup that is under way; a setup for
/// an account that is no longer signed in is left to fail on the bound
/// remote.

final class AccountSetupFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SetupOutcome>, String> {
  AccountSetupFamily._()
    : super(
        retry: null,
        name: r'accountSetupProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Preparation of the local database of account [userId] (spec §5.2). Kept
  /// alive by the account database and the router while that account is
  /// signed in, and run again on the next sign-in, since the database may have
  /// been deleted meanwhile. Never fails: errors are [SetupFailed].
  ///
  /// Reads (not watches) the bootstrap: it is rebuilt when the session
  /// changes, and that must not restart a setup that is under way; a setup for
  /// an account that is no longer signed in is left to fail on the bound
  /// remote.

  AccountSetupProvider call(String userId) =>
      AccountSetupProvider._(argument: userId, from: this);

  @override
  String toString() => r'accountSetupProvider';
}

/// Setup state of the signed-in account; `null` when cloud is off or nobody
/// is signed in.

@ProviderFor(currentAccountSetup)
final currentAccountSetupProvider = CurrentAccountSetupProvider._();

/// Setup state of the signed-in account; `null` when cloud is off or nobody
/// is signed in.

final class CurrentAccountSetupProvider
    extends
        $FunctionalProvider<
          AsyncValue<SetupOutcome>?,
          AsyncValue<SetupOutcome>?,
          AsyncValue<SetupOutcome>?
        >
    with $Provider<AsyncValue<SetupOutcome>?> {
  /// Setup state of the signed-in account; `null` when cloud is off or nobody
  /// is signed in.
  CurrentAccountSetupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentAccountSetupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentAccountSetupHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<SetupOutcome>?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<SetupOutcome>? create(Ref ref) {
    return currentAccountSetup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<SetupOutcome>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<SetupOutcome>?>(value),
    );
  }
}

String _$currentAccountSetupHash() =>
    r'901b6d87552e7170e1753481c2d913a88a102674';

/// Sync engine of the signed-in account. `null` when cloud is off, nobody is
/// signed in, or the account database is not prepared yet.

@ProviderFor(syncEngine)
final syncEngineProvider = SyncEngineProvider._();

/// Sync engine of the signed-in account. `null` when cloud is off, nobody is
/// signed in, or the account database is not prepared yet.

final class SyncEngineProvider
    extends $FunctionalProvider<SyncEngine?, SyncEngine?, SyncEngine?>
    with $Provider<SyncEngine?> {
  /// Sync engine of the signed-in account. `null` when cloud is off, nobody is
  /// signed in, or the account database is not prepared yet.
  SyncEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncEngineHash();

  @$internal
  @override
  $ProviderElement<SyncEngine?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncEngine? create(Ref ref) {
    return syncEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncEngine? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncEngine?>(value),
    );
  }
}

String _$syncEngineHash() => r'f62740a982b8416072a86dd979dc71b6477a7d2c';

/// Whether the app is in the foreground. Set by `SyncRunner` from the app
/// lifecycle; sync never runs in the background.

@ProviderFor(AppForeground)
final appForegroundProvider = AppForegroundProvider._();

/// Whether the app is in the foreground. Set by `SyncRunner` from the app
/// lifecycle; sync never runs in the background.
final class AppForegroundProvider
    extends $NotifierProvider<AppForeground, bool> {
  /// Whether the app is in the foreground. Set by `SyncRunner` from the app
  /// lifecycle; sync never runs in the background.
  AppForegroundProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appForegroundProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appForegroundHash();

  @$internal
  @override
  AppForeground create() => AppForeground();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$appForegroundHash() => r'fa7d19b7fe55f18e581c5a926ca95acc1f5a330d';

/// Whether the app is in the foreground. Set by `SyncRunner` from the app
/// lifecycle; sync never runs in the background.

abstract class _$AppForeground extends $Notifier<bool> {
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

/// Scheduler of the signed-in account's sync cycles (spec §5.3.6). `null`
/// when there is no engine. Rebuilt for each account: the previous one is
/// disposed, which stops its timers and drops a cycle still in flight.

@ProviderFor(syncScheduler)
final syncSchedulerProvider = SyncSchedulerProvider._();

/// Scheduler of the signed-in account's sync cycles (spec §5.3.6). `null`
/// when there is no engine. Rebuilt for each account: the previous one is
/// disposed, which stops its timers and drops a cycle still in flight.

final class SyncSchedulerProvider
    extends $FunctionalProvider<SyncScheduler?, SyncScheduler?, SyncScheduler?>
    with $Provider<SyncScheduler?> {
  /// Scheduler of the signed-in account's sync cycles (spec §5.3.6). `null`
  /// when there is no engine. Rebuilt for each account: the previous one is
  /// disposed, which stops its timers and drops a cycle still in flight.
  SyncSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncSchedulerHash();

  @$internal
  @override
  $ProviderElement<SyncScheduler?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncScheduler? create(Ref ref) {
    return syncScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncScheduler? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncScheduler?>(value),
    );
  }
}

String _$syncSchedulerHash() => r'e13cec277ff222c2bd78abd3ed3245a887c7fa30';

/// Whether the first sync cycle of this session has finished (completed or
/// not). Generators that derive rows from synced data (recurring
/// occurrences) wait for it, so they see what other devices already
/// generated. Always `true` when cloud is off.

@ProviderFor(FirstPullDone)
final firstPullDoneProvider = FirstPullDoneProvider._();

/// Whether the first sync cycle of this session has finished (completed or
/// not). Generators that derive rows from synced data (recurring
/// occurrences) wait for it, so they see what other devices already
/// generated. Always `true` when cloud is off.
final class FirstPullDoneProvider
    extends $NotifierProvider<FirstPullDone, bool> {
  /// Whether the first sync cycle of this session has finished (completed or
  /// not). Generators that derive rows from synced data (recurring
  /// occurrences) wait for it, so they see what other devices already
  /// generated. Always `true` when cloud is off.
  FirstPullDoneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'firstPullDoneProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$firstPullDoneHash();

  @$internal
  @override
  FirstPullDone create() => FirstPullDone();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$firstPullDoneHash() => r'e387099ce7dd0698295706af373d35cf09c187eb';

/// Whether the first sync cycle of this session has finished (completed or
/// not). Generators that derive rows from synced data (recurring
/// occurrences) wait for it, so they see what other devices already
/// generated. Always `true` when cloud is off.

abstract class _$FirstPullDone extends $Notifier<bool> {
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

/// Sync state for Más > Cuenta; [SyncStatus] with no data when there is no
/// engine. Recomputed when the database changes or a cycle starts or ends.

@ProviderFor(syncStatus)
final syncStatusProvider = SyncStatusProvider._();

/// Sync state for Más > Cuenta; [SyncStatus] with no data when there is no
/// engine. Recomputed when the database changes or a cycle starts or ends.

final class SyncStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncStatus>,
          SyncStatus,
          Stream<SyncStatus>
        >
    with $FutureModifier<SyncStatus>, $StreamProvider<SyncStatus> {
  /// Sync state for Más > Cuenta; [SyncStatus] with no data when there is no
  /// engine. Recomputed when the database changes or a cycle starts or ends.
  SyncStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStatusHash();

  @$internal
  @override
  $StreamProviderElement<SyncStatus> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<SyncStatus> create(Ref ref) {
    return syncStatus(ref);
  }
}

String _$syncStatusHash() => r'd030dc8978e26eb164cb5d7d9119dd2ede77706c';

@ProviderFor(accountDataEraser)
final accountDataEraserProvider = AccountDataEraserProvider._();

final class AccountDataEraserProvider
    extends
        $FunctionalProvider<
          AccountDataEraser,
          AccountDataEraser,
          AccountDataEraser
        >
    with $Provider<AccountDataEraser> {
  AccountDataEraserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountDataEraserProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountDataEraserHash();

  @$internal
  @override
  $ProviderElement<AccountDataEraser> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountDataEraser create(Ref ref) {
    return accountDataEraser(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountDataEraser value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountDataEraser>(value),
    );
  }
}

String _$accountDataEraserHash() => r'a02b117a7852ff63e6c1baa66df656bb4b5d774f';

/// Deletes the local database of an account the server says no longer
/// exists (spec §5.1; the `finan` it adopted stays: nobody confirmed that on
/// this device), and retries at start the deletions that failed
/// before. Kept alive by `SyncRunner` while cloud is on.

@ProviderFor(accountGoneCleanup)
final accountGoneCleanupProvider = AccountGoneCleanupProvider._();

/// Deletes the local database of an account the server says no longer
/// exists (spec §5.1; the `finan` it adopted stays: nobody confirmed that on
/// this device), and retries at start the deletions that failed
/// before. Kept alive by `SyncRunner` while cloud is on.

final class AccountGoneCleanupProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Deletes the local database of an account the server says no longer
  /// exists (spec §5.1; the `finan` it adopted stays: nobody confirmed that on
  /// this device), and retries at start the deletions that failed
  /// before. Kept alive by `SyncRunner` while cloud is on.
  AccountGoneCleanupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountGoneCleanupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountGoneCleanupHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return accountGoneCleanup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$accountGoneCleanupHash() =>
    r'f4c6453ffad02971baf67ba04e7e979bb052515c';
