// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(exchangeRateRepository)
final exchangeRateRepositoryProvider = ExchangeRateRepositoryProvider._();

final class ExchangeRateRepositoryProvider
    extends
        $FunctionalProvider<
          ExchangeRateRepository,
          ExchangeRateRepository,
          ExchangeRateRepository
        >
    with $Provider<ExchangeRateRepository> {
  ExchangeRateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exchangeRateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exchangeRateRepositoryHash();

  @$internal
  @override
  $ProviderElement<ExchangeRateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExchangeRateRepository create(Ref ref) {
    return exchangeRateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExchangeRateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExchangeRateRepository>(value),
    );
  }
}

String _$exchangeRateRepositoryHash() =>
    r'91412811030e9ff18845721213087a5048fdf1a2';

@ProviderFor(exchangeRateHistory)
final exchangeRateHistoryProvider = ExchangeRateHistoryProvider._();

final class ExchangeRateHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ExchangeRate>>,
          List<ExchangeRate>,
          Stream<List<ExchangeRate>>
        >
    with
        $FutureModifier<List<ExchangeRate>>,
        $StreamProvider<List<ExchangeRate>> {
  ExchangeRateHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exchangeRateHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exchangeRateHistoryHash();

  @$internal
  @override
  $StreamProviderElement<List<ExchangeRate>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ExchangeRate>> create(Ref ref) {
    return exchangeRateHistory(ref);
  }
}

String _$exchangeRateHistoryHash() =>
    r'58b5defde9df3634e9984b9bdd80dbc183d8453a';

/// Latest known rate of each currency into the base currency.

@ProviderFor(latestRatesToBase)
final latestRatesToBaseProvider = LatestRatesToBaseProvider._();

/// Latest known rate of each currency into the base currency.

final class LatestRatesToBaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Latest known rate of each currency into the base currency.
  LatestRatesToBaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'latestRatesToBaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$latestRatesToBaseHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    return latestRatesToBase(ref);
  }
}

String _$latestRatesToBaseHash() => r'6b65d1912272fd73ac053ae49de0debf01c107f6';
