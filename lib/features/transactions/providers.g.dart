// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(transactionRepository)
final transactionRepositoryProvider = TransactionRepositoryProvider._();

final class TransactionRepositoryProvider
    extends
        $FunctionalProvider<
          TransactionRepository,
          TransactionRepository,
          TransactionRepository
        >
    with $Provider<TransactionRepository> {
  TransactionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'transactionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$transactionRepositoryHash();

  @$internal
  @override
  $ProviderElement<TransactionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TransactionRepository create(Ref ref) {
    return transactionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TransactionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TransactionRepository>(value),
    );
  }
}

String _$transactionRepositoryHash() =>
    r'3cd9c8dee6f07b1b388954010ebbcec4c54678ee';

@ProviderFor(transactions)
final transactionsProvider = TransactionsFamily._();

final class TransactionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TransactionEntry>>,
          List<TransactionEntry>,
          Stream<List<TransactionEntry>>
        >
    with
        $FutureModifier<List<TransactionEntry>>,
        $StreamProvider<List<TransactionEntry>> {
  TransactionsProvider._({
    required TransactionsFamily super.from,
    required String? super.argument,
  }) : super(
         retry: null,
         name: r'transactionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$transactionsHash();

  @override
  String toString() {
    return r'transactionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<TransactionEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TransactionEntry>> create(Ref ref) {
    final argument = this.argument as String?;
    return transactions(ref, accountId: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TransactionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$transactionsHash() => r'fa405a150b984d5dc791e8b7429962186d939641';

final class TransactionsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<TransactionEntry>>, String?> {
  TransactionsFamily._()
    : super(
        retry: null,
        name: r'transactionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  TransactionsProvider call({String? accountId}) =>
      TransactionsProvider._(argument: accountId, from: this);

  @override
  String toString() => r'transactionsProvider';
}

@ProviderFor(transactionById)
final transactionByIdProvider = TransactionByIdFamily._();

final class TransactionByIdProvider
    extends
        $FunctionalProvider<
          AsyncValue<TransactionEntry?>,
          TransactionEntry?,
          FutureOr<TransactionEntry?>
        >
    with
        $FutureModifier<TransactionEntry?>,
        $FutureProvider<TransactionEntry?> {
  TransactionByIdProvider._({
    required TransactionByIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'transactionByIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$transactionByIdHash();

  @override
  String toString() {
    return r'transactionByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<TransactionEntry?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TransactionEntry?> create(Ref ref) {
    final argument = this.argument as String;
    return transactionById(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TransactionByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$transactionByIdHash() => r'2bc9169511ac4964768ddaf732b0493fbf08be8b';

final class TransactionByIdFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<TransactionEntry?>, String> {
  TransactionByIdFamily._()
    : super(
        retry: null,
        name: r'transactionByIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  TransactionByIdProvider call(String id) =>
      TransactionByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'transactionByIdProvider';
}

/// Category ids most recently used by transactions of [kind], newest first.

@ProviderFor(recentCategoryIds)
final recentCategoryIdsProvider = RecentCategoryIdsFamily._();

/// Category ids most recently used by transactions of [kind], newest first.

final class RecentCategoryIdsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          Stream<List<String>>
        >
    with $FutureModifier<List<String>>, $StreamProvider<List<String>> {
  /// Category ids most recently used by transactions of [kind], newest first.
  RecentCategoryIdsProvider._({
    required RecentCategoryIdsFamily super.from,
    required TransactionKind super.argument,
  }) : super(
         retry: null,
         name: r'recentCategoryIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentCategoryIdsHash();

  @override
  String toString() {
    return r'recentCategoryIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<String>> create(Ref ref) {
    final argument = this.argument as TransactionKind;
    return recentCategoryIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentCategoryIdsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentCategoryIdsHash() => r'ad764e0866acb3864cab073cc0cc33317f048ab9';

/// Category ids most recently used by transactions of [kind], newest first.

final class RecentCategoryIdsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<String>>, TransactionKind> {
  RecentCategoryIdsFamily._()
    : super(
        retry: null,
        name: r'recentCategoryIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Category ids most recently used by transactions of [kind], newest first.

  RecentCategoryIdsProvider call(TransactionKind kind) =>
      RecentCategoryIdsProvider._(argument: kind, from: this);

  @override
  String toString() => r'recentCategoryIdsProvider';
}

/// Income/expense of the current calendar month in base currency.

@ProviderFor(currentMonthTotals)
final currentMonthTotalsProvider = CurrentMonthTotalsProvider._();

/// Income/expense of the current calendar month in base currency.

final class CurrentMonthTotalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PeriodTotals>,
          PeriodTotals,
          Stream<PeriodTotals>
        >
    with $FutureModifier<PeriodTotals>, $StreamProvider<PeriodTotals> {
  /// Income/expense of the current calendar month in base currency.
  CurrentMonthTotalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentMonthTotalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentMonthTotalsHash();

  @$internal
  @override
  $StreamProviderElement<PeriodTotals> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<PeriodTotals> create(Ref ref) {
    return currentMonthTotals(ref);
  }
}

String _$currentMonthTotalsHash() =>
    r'28ff376f606f44d19d32697aec18397cfe26fa9a';

/// Filter currently applied on the transactions screen.

@ProviderFor(ActiveTransactionFilter)
final activeTransactionFilterProvider = ActiveTransactionFilterProvider._();

/// Filter currently applied on the transactions screen.
final class ActiveTransactionFilterProvider
    extends $NotifierProvider<ActiveTransactionFilter, TransactionFilter> {
  /// Filter currently applied on the transactions screen.
  ActiveTransactionFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeTransactionFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeTransactionFilterHash();

  @$internal
  @override
  ActiveTransactionFilter create() => ActiveTransactionFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TransactionFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TransactionFilter>(value),
    );
  }
}

String _$activeTransactionFilterHash() =>
    r'af81fc3d5259b7e1047fbba013803697b6105168';

/// Filter currently applied on the transactions screen.

abstract class _$ActiveTransactionFilter extends $Notifier<TransactionFilter> {
  TransactionFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TransactionFilter, TransactionFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TransactionFilter, TransactionFilter>,
              TransactionFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// True while something outside the transactions screen (the `/` shortcut)
/// waits for its search box to take the focus.

@ProviderFor(TransactionSearchRequest)
final transactionSearchRequestProvider = TransactionSearchRequestProvider._();

/// True while something outside the transactions screen (the `/` shortcut)
/// waits for its search box to take the focus.
final class TransactionSearchRequestProvider
    extends $NotifierProvider<TransactionSearchRequest, bool> {
  /// True while something outside the transactions screen (the `/` shortcut)
  /// waits for its search box to take the focus.
  TransactionSearchRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'transactionSearchRequestProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$transactionSearchRequestHash();

  @$internal
  @override
  TransactionSearchRequest create() => TransactionSearchRequest();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$transactionSearchRequestHash() =>
    r'06e6b6c4c1fe63b653a083efcab0b4e355ad1b52';

/// True while something outside the transactions screen (the `/` shortcut)
/// waits for its search box to take the focus.

abstract class _$TransactionSearchRequest extends $Notifier<bool> {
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

/// Transactions matching the active filter (SQL + in-memory criteria).

@ProviderFor(filteredTransactions)
final filteredTransactionsProvider = FilteredTransactionsProvider._();

/// Transactions matching the active filter (SQL + in-memory criteria).

final class FilteredTransactionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TransactionEntry>>,
          List<TransactionEntry>,
          Stream<List<TransactionEntry>>
        >
    with
        $FutureModifier<List<TransactionEntry>>,
        $StreamProvider<List<TransactionEntry>> {
  /// Transactions matching the active filter (SQL + in-memory criteria).
  FilteredTransactionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filteredTransactionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filteredTransactionsHash();

  @$internal
  @override
  $StreamProviderElement<List<TransactionEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TransactionEntry>> create(Ref ref) {
    return filteredTransactions(ref);
  }
}

String _$filteredTransactionsHash() =>
    r'6976df57992ae10ad88e1c06e5b6e05bcad1e998';
