// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(accountRepository)
final accountRepositoryProvider = AccountRepositoryProvider._();

final class AccountRepositoryProvider
    extends $FunctionalProvider<AccountRepository, AccountRepository, AccountRepository>
    with $Provider<AccountRepository> {
  AccountRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccountRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountRepository create(Ref ref) {
    return accountRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountRepository>(value),
    );
  }
}

String _$accountRepositoryHash() => r'80300ef18dda49e277774c0139eb00b73d2cf442';

@ProviderFor(accounts)
final accountsProvider = AccountsFamily._();

final class AccountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AccountWithBalance>>,
          List<AccountWithBalance>,
          Stream<List<AccountWithBalance>>
        >
    with $FutureModifier<List<AccountWithBalance>>, $StreamProvider<List<AccountWithBalance>> {
  AccountsProvider._({
    required AccountsFamily super.from,
    required ({bool includeArchived, bool includeLoanAccounts}) super.argument,
  }) : super(
         retry: null,
         name: r'accountsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountsHash();

  @override
  String toString() {
    return r'accountsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<AccountWithBalance>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<AccountWithBalance>> create(Ref ref) {
    final argument = this.argument as ({bool includeArchived, bool includeLoanAccounts});
    return accounts(
      ref,
      includeArchived: argument.includeArchived,
      includeLoanAccounts: argument.includeLoanAccounts,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AccountsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountsHash() => r'3bb4823b983adcce50435fba92f7111aa590a0b4';

final class AccountsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<AccountWithBalance>>,
          ({bool includeArchived, bool includeLoanAccounts})
        > {
  AccountsFamily._()
    : super(
        retry: null,
        name: r'accountsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AccountsProvider call({bool includeArchived = false, bool includeLoanAccounts = false}) =>
      AccountsProvider._(
        argument: (includeArchived: includeArchived, includeLoanAccounts: includeLoanAccounts),
        from: this,
      );

  @override
  String toString() => r'accountsProvider';
}

@ProviderFor(account)
final accountProvider = AccountFamily._();

final class AccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccountWithBalance?>,
          AccountWithBalance?,
          Stream<AccountWithBalance?>
        >
    with $FutureModifier<AccountWithBalance?>, $StreamProvider<AccountWithBalance?> {
  AccountProvider._({required AccountFamily super.from, required String super.argument})
    : super(
        retry: null,
        name: r'accountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountHash();

  @override
  String toString() {
    return r'accountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<AccountWithBalance?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<AccountWithBalance?> create(Ref ref) {
    final argument = this.argument as String;
    return account(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AccountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountHash() => r'273dcf81e6d3296b3ba77f85fccbd33145b0a5d4';

final class AccountFamily extends $Family
    with $FunctionalFamilyOverride<Stream<AccountWithBalance?>, String> {
  AccountFamily._()
    : super(
        retry: null,
        name: r'accountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AccountProvider call(String id) => AccountProvider._(argument: id, from: this);

  @override
  String toString() => r'accountProvider';
}

/// All accounts (archived and loan accounts included) by id, for labels.

@ProviderFor(accountsById)
final accountsByIdProvider = AccountsByIdProvider._();

/// All accounts (archived and loan accounts included) by id, for labels.

final class AccountsByIdProvider
    extends $FunctionalProvider<Map<String, Account>, Map<String, Account>, Map<String, Account>>
    with $Provider<Map<String, Account>> {
  /// All accounts (archived and loan accounts included) by id, for labels.
  AccountsByIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountsByIdProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountsByIdHash();

  @$internal
  @override
  $ProviderElement<Map<String, Account>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Map<String, Account> create(Ref ref) {
    return accountsById(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, Account> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, Account>>(value),
    );
  }
}

String _$accountsByIdHash() => r'51deddfcfcbee81be9ca44fcd837592a1e264ac9';

@ProviderFor(mainWalletRepository)
final mainWalletRepositoryProvider = MainWalletRepositoryProvider._();

final class MainWalletRepositoryProvider
    extends $FunctionalProvider<MainWalletRepository, MainWalletRepository, MainWalletRepository>
    with $Provider<MainWalletRepository> {
  MainWalletRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mainWalletRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mainWalletRepositoryHash();

  @$internal
  @override
  $ProviderElement<MainWalletRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MainWalletRepository create(Ref ref) {
    return mainWalletRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MainWalletRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MainWalletRepository>(value),
    );
  }
}

String _$mainWalletRepositoryHash() => r'6012bc39f3200957b77556da67bc8a6514686650';

/// Id of the main cash account by currency (see [MainWalletRepository]).

@ProviderFor(mainWallets)
final mainWalletsProvider = MainWalletsProvider._();

/// Id of the main cash account by currency (see [MainWalletRepository]).

final class MainWalletsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, String>>,
          Map<String, String>,
          Stream<Map<String, String>>
        >
    with $FutureModifier<Map<String, String>>, $StreamProvider<Map<String, String>> {
  /// Id of the main cash account by currency (see [MainWalletRepository]).
  MainWalletsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mainWalletsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mainWalletsHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, String>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Map<String, String>> create(Ref ref) {
    return mainWallets(ref);
  }
}

String _$mainWalletsHash() => r'46e59a2ff59b082730af12a84cc183ae1d8cee9b';
