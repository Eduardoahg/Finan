// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upcoming_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Local `YYYY-MM-DD` of today.

@ProviderFor(upcomingToday)
final upcomingTodayProvider = UpcomingTodayProvider._();

/// Local `YYYY-MM-DD` of today.

final class UpcomingTodayProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Local `YYYY-MM-DD` of today.
  UpcomingTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingTodayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingTodayHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return upcomingToday(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$upcomingTodayHash() => r'fd6fcd302707e21b2272563e3d7eaed808b269c4';

/// Transactions dated after today. Balances already include them.

@ProviderFor(upcomingFutureDated)
final upcomingFutureDatedProvider = UpcomingFutureDatedProvider._();

/// Transactions dated after today. Balances already include them.

final class UpcomingFutureDatedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TransactionEntry>>,
          List<TransactionEntry>,
          Stream<List<TransactionEntry>>
        >
    with
        $FutureModifier<List<TransactionEntry>>,
        $StreamProvider<List<TransactionEntry>> {
  /// Transactions dated after today. Balances already include them.
  UpcomingFutureDatedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingFutureDatedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingFutureDatedHash();

  @$internal
  @override
  $StreamProviderElement<List<TransactionEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TransactionEntry>> create(Ref ref) {
    return upcomingFutureDated(ref);
  }
}

String _$upcomingFutureDatedHash() =>
    r'cb83ae6b3034302e8c759e93a60529bbe77c7dd7';

/// Loan installments as movements; null while inputs load.

@ProviderFor(upcomingLoanSchedule)
final upcomingLoanScheduleProvider = UpcomingLoanScheduleProvider._();

/// Loan installments as movements; null while inputs load.

final class UpcomingLoanScheduleProvider
    extends
        $FunctionalProvider<
          UpcomingLoanSchedule?,
          UpcomingLoanSchedule?,
          UpcomingLoanSchedule?
        >
    with $Provider<UpcomingLoanSchedule?> {
  /// Loan installments as movements; null while inputs load.
  UpcomingLoanScheduleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingLoanScheduleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingLoanScheduleHash();

  @$internal
  @override
  $ProviderElement<UpcomingLoanSchedule?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpcomingLoanSchedule? create(Ref ref) {
    return upcomingLoanSchedule(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpcomingLoanSchedule? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpcomingLoanSchedule?>(value),
    );
  }
}

String _$upcomingLoanScheduleHash() =>
    r'8a70f228d7777a721930b1f387498861cf6858cb';

/// Daily balance projection per account id; null while inputs load.

@ProviderFor(upcomingProjection)
final upcomingProjectionProvider = UpcomingProjectionProvider._();

/// Daily balance projection per account id; null while inputs load.

final class UpcomingProjectionProvider
    extends
        $FunctionalProvider<
          Map<String, AccountProjection>?,
          Map<String, AccountProjection>?,
          Map<String, AccountProjection>?
        >
    with $Provider<Map<String, AccountProjection>?> {
  /// Daily balance projection per account id; null while inputs load.
  UpcomingProjectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingProjectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingProjectionHash();

  @$internal
  @override
  $ProviderElement<Map<String, AccountProjection>?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<String, AccountProjection>? create(Ref ref) {
    return upcomingProjection(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, AccountProjection>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, AccountProjection>?>(
        value,
      ),
    );
  }
}

String _$upcomingProjectionHash() =>
    r'623df85f762b44215af1bdbbc9d6841e2315f538';

/// Expense outflows per day in base currency (calendar window).

@ProviderFor(upcomingOutflows)
final upcomingOutflowsProvider = UpcomingOutflowsFamily._();

/// Expense outflows per day in base currency (calendar window).

final class UpcomingOutflowsProvider
    extends
        $FunctionalProvider<
          UpcomingOutflowsByDay?,
          UpcomingOutflowsByDay?,
          UpcomingOutflowsByDay?
        >
    with $Provider<UpcomingOutflowsByDay?> {
  /// Expense outflows per day in base currency (calendar window).
  UpcomingOutflowsProvider._({
    required UpcomingOutflowsFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'upcomingOutflowsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$upcomingOutflowsHash();

  @override
  String toString() {
    return r'upcomingOutflowsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<UpcomingOutflowsByDay?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpcomingOutflowsByDay? create(Ref ref) {
    final argument = this.argument as int;
    return upcomingOutflows(ref, days: argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpcomingOutflowsByDay? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpcomingOutflowsByDay?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UpcomingOutflowsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$upcomingOutflowsHash() => r'2ce84d0b9537ffd37a97b6176cac28eade00ca49';

/// Expense outflows per day in base currency (calendar window).

final class UpcomingOutflowsFamily extends $Family
    with $FunctionalFamilyOverride<UpcomingOutflowsByDay?, int> {
  UpcomingOutflowsFamily._()
    : super(
        retry: null,
        name: r'upcomingOutflowsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Expense outflows per day in base currency (calendar window).

  UpcomingOutflowsProvider call({int days = _heatmapDays}) =>
      UpcomingOutflowsProvider._(argument: days, from: this);

  @override
  String toString() => r'upcomingOutflowsProvider';
}

@ProviderFor(upcomingByCategory)
final upcomingByCategoryProvider = UpcomingByCategoryFamily._();

final class UpcomingByCategoryProvider
    extends
        $FunctionalProvider<
          UpcomingOutflowsByCategory?,
          UpcomingOutflowsByCategory?,
          UpcomingOutflowsByCategory?
        >
    with $Provider<UpcomingOutflowsByCategory?> {
  UpcomingByCategoryProvider._({
    required UpcomingByCategoryFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'upcomingByCategoryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$upcomingByCategoryHash();

  @override
  String toString() {
    return r'upcomingByCategoryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<UpcomingOutflowsByCategory?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpcomingOutflowsByCategory? create(Ref ref) {
    final argument = this.argument as int;
    return upcomingByCategory(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpcomingOutflowsByCategory? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpcomingOutflowsByCategory?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UpcomingByCategoryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$upcomingByCategoryHash() =>
    r'3f0749cd971c966b7c6cbff0af069cc4ac95d7ce';

final class UpcomingByCategoryFamily extends $Family
    with $FunctionalFamilyOverride<UpcomingOutflowsByCategory?, int> {
  UpcomingByCategoryFamily._()
    : super(
        retry: null,
        name: r'upcomingByCategoryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UpcomingByCategoryProvider call(int days) =>
      UpcomingByCategoryProvider._(argument: days, from: this);

  @override
  String toString() => r'upcomingByCategoryProvider';
}

@ProviderFor(upcomingAnnualCost)
final upcomingAnnualCostProvider = UpcomingAnnualCostProvider._();

final class UpcomingAnnualCostProvider
    extends
        $FunctionalProvider<
          AnnualCostSummary?,
          AnnualCostSummary?,
          AnnualCostSummary?
        >
    with $Provider<AnnualCostSummary?> {
  UpcomingAnnualCostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingAnnualCostProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingAnnualCostHash();

  @$internal
  @override
  $ProviderElement<AnnualCostSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnnualCostSummary? create(Ref ref) {
    return upcomingAnnualCost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnnualCostSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnnualCostSummary?>(value),
    );
  }
}

String _$upcomingAnnualCostHash() =>
    r'fc9390d1a48992f7486572ba047e5bbaefb119f3';

/// Base currency code; null while settings load.

@ProviderFor(upcomingBaseCurrency)
final upcomingBaseCurrencyProvider = UpcomingBaseCurrencyProvider._();

/// Base currency code; null while settings load.

final class UpcomingBaseCurrencyProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Base currency code; null while settings load.
  UpcomingBaseCurrencyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingBaseCurrencyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingBaseCurrencyHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return upcomingBaseCurrency(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$upcomingBaseCurrencyHash() =>
    r'4ee45965cdf5ae16d6ed01b8af18645437f7a14f';

/// Occurrences of active rules and open loan installments in the next
/// [upcomingHorizonDays] days.

@ProviderFor(upcomingOccurrences)
final upcomingOccurrencesProvider = UpcomingOccurrencesProvider._();

/// Occurrences of active rules and open loan installments in the next
/// [upcomingHorizonDays] days.

final class UpcomingOccurrencesProvider
    extends
        $FunctionalProvider<
          List<UpcomingItem>,
          List<UpcomingItem>,
          List<UpcomingItem>
        >
    with $Provider<List<UpcomingItem>> {
  /// Occurrences of active rules and open loan installments in the next
  /// [upcomingHorizonDays] days.
  UpcomingOccurrencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingOccurrencesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingOccurrencesHash();

  @$internal
  @override
  $ProviderElement<List<UpcomingItem>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<UpcomingItem> create(Ref ref) {
    return upcomingOccurrences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<UpcomingItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<UpcomingItem>>(value),
    );
  }
}

String _$upcomingOccurrencesHash() =>
    r'b8fa50e709539ff3a6fe9ae2b302fcf5b640f60a';

/// Null while inputs load, or when there is nothing to show.

@ProviderFor(upcomingWeek)
final upcomingWeekProvider = UpcomingWeekProvider._();

/// Null while inputs load, or when there is nothing to show.

final class UpcomingWeekProvider
    extends
        $FunctionalProvider<
          UpcomingWeekSummary?,
          UpcomingWeekSummary?,
          UpcomingWeekSummary?
        >
    with $Provider<UpcomingWeekSummary?> {
  /// Null while inputs load, or when there is nothing to show.
  UpcomingWeekProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingWeekProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingWeekHash();

  @$internal
  @override
  $ProviderElement<UpcomingWeekSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpcomingWeekSummary? create(Ref ref) {
    return upcomingWeek(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpcomingWeekSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpcomingWeekSummary?>(value),
    );
  }
}

String _$upcomingWeekHash() => r'634f7f8633246f4bbfdae99c2fb8159b0240ad14';
