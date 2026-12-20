// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cardRepository)
final cardRepositoryProvider = CardRepositoryProvider._();

final class CardRepositoryProvider
    extends $FunctionalProvider<CardRepository, CardRepository, CardRepository>
    with $Provider<CardRepository> {
  CardRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardRepositoryHash();

  @$internal
  @override
  $ProviderElement<CardRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CardRepository create(Ref ref) {
    return cardRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CardRepository>(value),
    );
  }
}

String _$cardRepositoryHash() => r'36207412d5ec1e61ee33af06fe6b68c1bd33b67b';

/// Cycle of one credit card; null without a statement day.

@ProviderFor(cardCycle)
final cardCycleProvider = CardCycleFamily._();

/// Cycle of one credit card; null without a statement day.

final class CardCycleProvider
    extends
        $FunctionalProvider<
          AsyncValue<CardCycleView?>,
          CardCycleView?,
          Stream<CardCycleView?>
        >
    with $FutureModifier<CardCycleView?>, $StreamProvider<CardCycleView?> {
  /// Cycle of one credit card; null without a statement day.
  CardCycleProvider._({
    required CardCycleFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cardCycleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cardCycleHash();

  @override
  String toString() {
    return r'cardCycleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<CardCycleView?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<CardCycleView?> create(Ref ref) {
    final argument = this.argument as String;
    return cardCycle(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CardCycleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cardCycleHash() => r'bd9fe5e0d85a44f225639d8412668474d6dea223';

/// Cycle of one credit card; null without a statement day.

final class CardCycleFamily extends $Family
    with $FunctionalFamilyOverride<Stream<CardCycleView?>, String> {
  CardCycleFamily._()
    : super(
        retry: null,
        name: r'cardCycleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Cycle of one credit card; null without a statement day.

  CardCycleProvider call(String accountId) =>
      CardCycleProvider._(argument: accountId, from: this);

  @override
  String toString() => r'cardCycleProvider';
}

/// Id of the card charges category, created when missing (cards created
/// before it existed get it when their detail opens).

@ProviderFor(cardChargesCategory)
final cardChargesCategoryProvider = CardChargesCategoryProvider._();

/// Id of the card charges category, created when missing (cards created
/// before it existed get it when their detail opens).

final class CardChargesCategoryProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// Id of the card charges category, created when missing (cards created
  /// before it existed get it when their detail opens).
  CardChargesCategoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardChargesCategoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardChargesCategoryHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return cardChargesCategory(ref);
  }
}

String _$cardChargesCategoryHash() =>
    r'f075be37b7ff9d8994c01c9832bdff3b78aa44a4';

/// Cycles of every credit card with a statement day, by account id.

@ProviderFor(cardCycles)
final cardCyclesProvider = CardCyclesProvider._();

/// Cycles of every credit card with a statement day, by account id.

final class CardCyclesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, CardCycleView>>,
          Map<String, CardCycleView>,
          Stream<Map<String, CardCycleView>>
        >
    with
        $FutureModifier<Map<String, CardCycleView>>,
        $StreamProvider<Map<String, CardCycleView>> {
  /// Cycles of every credit card with a statement day, by account id.
  CardCyclesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardCyclesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardCyclesHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, CardCycleView>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, CardCycleView>> create(Ref ref) {
    return cardCycles(ref);
  }
}

String _$cardCyclesHash() => r'532994213f85de5caf248b469d9fb560a6a91446';
