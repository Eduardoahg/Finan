// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(insightsRepository)
final insightsRepositoryProvider = InsightsRepositoryProvider._();

final class InsightsRepositoryProvider
    extends $FunctionalProvider<InsightsRepository, InsightsRepository, InsightsRepository>
    with $Provider<InsightsRepository> {
  InsightsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'insightsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$insightsRepositoryHash();

  @$internal
  @override
  $ProviderElement<InsightsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  InsightsRepository create(Ref ref) {
    return insightsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InsightsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InsightsRepository>(value),
    );
  }
}

String _$insightsRepositoryHash() => r'97e259961e47a4281c2583432aa885c6e9ecd31f';

/// What the assistant has to say today, recomputed when expenses change.

@ProviderFor(insights)
final insightsProvider = InsightsProvider._();

/// What the assistant has to say today, recomputed when expenses change.

final class InsightsProvider
    extends $FunctionalProvider<AsyncValue<List<Insight>>, List<Insight>, Stream<List<Insight>>>
    with $FutureModifier<List<Insight>>, $StreamProvider<List<Insight>> {
  /// What the assistant has to say today, recomputed when expenses change.
  InsightsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'insightsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$insightsHash();

  @$internal
  @override
  $StreamProviderElement<List<Insight>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Insight>> create(Ref ref) {
    return insights(ref);
  }
}

String _$insightsHash() => r'bc637df891a2049d838634d2e271c1e3a157f9f4';
