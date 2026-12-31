// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reportsRepository)
final reportsRepositoryProvider = ReportsRepositoryProvider._();

final class ReportsRepositoryProvider
    extends
        $FunctionalProvider<
          ReportsRepository,
          ReportsRepository,
          ReportsRepository
        >
    with $Provider<ReportsRepository> {
  ReportsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reportsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reportsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReportsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReportsRepository create(Ref ref) {
    return reportsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReportsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReportsRepository>(value),
    );
  }
}

String _$reportsRepositoryHash() => r'2be85c1f56974a48d658575c710b229b2dc598dc';

/// Period currently selected on the reports screen.

@ProviderFor(SelectedReportPeriod)
final selectedReportPeriodProvider = SelectedReportPeriodProvider._();

/// Period currently selected on the reports screen.
final class SelectedReportPeriodProvider
    extends $NotifierProvider<SelectedReportPeriod, ReportPeriod> {
  /// Period currently selected on the reports screen.
  SelectedReportPeriodProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedReportPeriodProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedReportPeriodHash();

  @$internal
  @override
  SelectedReportPeriod create() => SelectedReportPeriod();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReportPeriod value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReportPeriod>(value),
    );
  }
}

String _$selectedReportPeriodHash() =>
    r'82647065050a72459013c69de50c3dc84d5d7dc5';

/// Period currently selected on the reports screen.

abstract class _$SelectedReportPeriod extends $Notifier<ReportPeriod> {
  ReportPeriod build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReportPeriod, ReportPeriod>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReportPeriod, ReportPeriod>,
              ReportPeriod,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(reportRange)
final reportRangeProvider = ReportRangeProvider._();

final class ReportRangeProvider
    extends $FunctionalProvider<DateRange, DateRange, DateRange>
    with $Provider<DateRange> {
  ReportRangeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reportRangeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reportRangeHash();

  @$internal
  @override
  $ProviderElement<DateRange> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateRange create(Ref ref) {
    return reportRange(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateRange value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateRange>(value),
    );
  }
}

String _$reportRangeHash() => r'2cc94ac8e4200e027ec18e508025e1a9ed248691';

@ProviderFor(monthlyTotals)
final monthlyTotalsProvider = MonthlyTotalsProvider._();

final class MonthlyTotalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MonthTotals>>,
          List<MonthTotals>,
          Stream<List<MonthTotals>>
        >
    with
        $FutureModifier<List<MonthTotals>>,
        $StreamProvider<List<MonthTotals>> {
  MonthlyTotalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'monthlyTotalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$monthlyTotalsHash();

  @$internal
  @override
  $StreamProviderElement<List<MonthTotals>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<MonthTotals>> create(Ref ref) {
    return monthlyTotals(ref);
  }
}

String _$monthlyTotalsHash() => r'e0cc07d14b0a697bb15a27e063e79932ef4a26ec';

/// The last six months, whatever period the reports show.

@ProviderFor(lastMonthsTotals)
final lastMonthsTotalsProvider = LastMonthsTotalsProvider._();

/// The last six months, whatever period the reports show.

final class LastMonthsTotalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MonthTotals>>,
          List<MonthTotals>,
          Stream<List<MonthTotals>>
        >
    with
        $FutureModifier<List<MonthTotals>>,
        $StreamProvider<List<MonthTotals>> {
  /// The last six months, whatever period the reports show.
  LastMonthsTotalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastMonthsTotalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastMonthsTotalsHash();

  @$internal
  @override
  $StreamProviderElement<List<MonthTotals>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<MonthTotals>> create(Ref ref) {
    return lastMonthsTotals(ref);
  }
}

String _$lastMonthsTotalsHash() => r'fcb09c3294389aad5ad9dcc67b6fc7974690e3b4';

@ProviderFor(expenseByCategory)
final expenseByCategoryProvider = ExpenseByCategoryProvider._();

final class ExpenseByCategoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CategoryTotal>>,
          List<CategoryTotal>,
          Stream<List<CategoryTotal>>
        >
    with
        $FutureModifier<List<CategoryTotal>>,
        $StreamProvider<List<CategoryTotal>> {
  ExpenseByCategoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'expenseByCategoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$expenseByCategoryHash();

  @$internal
  @override
  $StreamProviderElement<List<CategoryTotal>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<CategoryTotal>> create(Ref ref) {
    return expenseByCategory(ref);
  }
}

String _$expenseByCategoryHash() => r'5623d15145da72a149335a64ef05982f408ee528';

@ProviderFor(incomeBySource)
final incomeBySourceProvider = IncomeBySourceProvider._();

final class IncomeBySourceProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SourceTotal>>,
          List<SourceTotal>,
          Stream<List<SourceTotal>>
        >
    with
        $FutureModifier<List<SourceTotal>>,
        $StreamProvider<List<SourceTotal>> {
  IncomeBySourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomeBySourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomeBySourceHash();

  @$internal
  @override
  $StreamProviderElement<List<SourceTotal>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SourceTotal>> create(Ref ref) {
    return incomeBySource(ref);
  }
}

String _$incomeBySourceHash() => r'4ac95a89fc72b7991d9b3cee8cff830a0a3bdb17';

@ProviderFor(totalsByCurrency)
final totalsByCurrencyProvider = TotalsByCurrencyProvider._();

final class TotalsByCurrencyProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CurrencyTotal>>,
          List<CurrencyTotal>,
          Stream<List<CurrencyTotal>>
        >
    with
        $FutureModifier<List<CurrencyTotal>>,
        $StreamProvider<List<CurrencyTotal>> {
  TotalsByCurrencyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'totalsByCurrencyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$totalsByCurrencyHash();

  @$internal
  @override
  $StreamProviderElement<List<CurrencyTotal>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<CurrencyTotal>> create(Ref ref) {
    return totalsByCurrency(ref);
  }
}

String _$totalsByCurrencyHash() => r'530eb460e9fe1fbf6d101cbb984d091a6babe842';
