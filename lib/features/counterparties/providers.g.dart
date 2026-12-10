// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(counterpartyRepository)
final counterpartyRepositoryProvider = CounterpartyRepositoryProvider._();

final class CounterpartyRepositoryProvider
    extends
        $FunctionalProvider<
          CounterpartyRepository,
          CounterpartyRepository,
          CounterpartyRepository
        >
    with $Provider<CounterpartyRepository> {
  CounterpartyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'counterpartyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$counterpartyRepositoryHash();

  @$internal
  @override
  $ProviderElement<CounterpartyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CounterpartyRepository create(Ref ref) {
    return counterpartyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CounterpartyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CounterpartyRepository>(value),
    );
  }
}

String _$counterpartyRepositoryHash() =>
    r'9e8a2601b21cbec7c0e9b320cc35d19a5d21b217';

@ProviderFor(counterparties)
final counterpartiesProvider = CounterpartiesFamily._();

final class CounterpartiesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Counterparty>>,
          List<Counterparty>,
          Stream<List<Counterparty>>
        >
    with
        $FutureModifier<List<Counterparty>>,
        $StreamProvider<List<Counterparty>> {
  CounterpartiesProvider._({
    required CounterpartiesFamily super.from,
    required CounterpartyType? super.argument,
  }) : super(
         retry: null,
         name: r'counterpartiesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$counterpartiesHash();

  @override
  String toString() {
    return r'counterpartiesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Counterparty>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Counterparty>> create(Ref ref) {
    final argument = this.argument as CounterpartyType?;
    return counterparties(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CounterpartiesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$counterpartiesHash() => r'9fed3c4cd7d49a8fae9b715afa65658d6362febf';

final class CounterpartiesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<Counterparty>>,
          CounterpartyType?
        > {
  CounterpartiesFamily._()
    : super(
        retry: null,
        name: r'counterpartiesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CounterpartiesProvider call(CounterpartyType? type) =>
      CounterpartiesProvider._(argument: type, from: this);

  @override
  String toString() => r'counterpartiesProvider';
}
