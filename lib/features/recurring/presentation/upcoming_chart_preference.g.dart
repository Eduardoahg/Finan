// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upcoming_chart_preference.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(upcomingChartStore)
final upcomingChartStoreProvider = UpcomingChartStoreProvider._();

final class UpcomingChartStoreProvider
    extends
        $FunctionalProvider<
          UpcomingChartStore,
          UpcomingChartStore,
          UpcomingChartStore
        >
    with $Provider<UpcomingChartStore> {
  UpcomingChartStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingChartStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingChartStoreHash();

  @$internal
  @override
  $ProviderElement<UpcomingChartStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpcomingChartStore create(Ref ref) {
    return upcomingChartStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpcomingChartStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpcomingChartStore>(value),
    );
  }
}

String _$upcomingChartStoreHash() =>
    r'a58e6da6eda55828685bec1ff6573f8b03de4fd2';

/// Chart chosen in "Próximos", persisted in `app_meta` (`upcoming.chart`).

@ProviderFor(UpcomingChartPreference)
final upcomingChartPreferenceProvider = UpcomingChartPreferenceProvider._();

/// Chart chosen in "Próximos", persisted in `app_meta` (`upcoming.chart`).
final class UpcomingChartPreferenceProvider
    extends $AsyncNotifierProvider<UpcomingChartPreference, UpcomingChart> {
  /// Chart chosen in "Próximos", persisted in `app_meta` (`upcoming.chart`).
  UpcomingChartPreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingChartPreferenceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingChartPreferenceHash();

  @$internal
  @override
  UpcomingChartPreference create() => UpcomingChartPreference();
}

String _$upcomingChartPreferenceHash() =>
    r'966d31d3fcf17f82a705395236e9a2598bf9e398';

/// Chart chosen in "Próximos", persisted in `app_meta` (`upcoming.chart`).

abstract class _$UpcomingChartPreference extends $AsyncNotifier<UpcomingChart> {
  FutureOr<UpcomingChart> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<UpcomingChart>, UpcomingChart>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<UpcomingChart>, UpcomingChart>,
              AsyncValue<UpcomingChart>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
