// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(courierRepository)
final courierRepositoryProvider = CourierRepositoryProvider._();

final class CourierRepositoryProvider
    extends
        $FunctionalProvider<
          CourierRepository,
          CourierRepository,
          CourierRepository
        >
    with $Provider<CourierRepository> {
  CourierRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'courierRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$courierRepositoryHash();

  @$internal
  @override
  $ProviderElement<CourierRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CourierRepository create(Ref ref) {
    return courierRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CourierRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CourierRepository>(value),
    );
  }
}

String _$courierRepositoryHash() => r'af15fb82b084ba88f147e9ec6b03e3b4aa02c601';

@ProviderFor(couriers)
final couriersProvider = CouriersProvider._();

final class CouriersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Courier>>,
          List<Courier>,
          Stream<List<Courier>>
        >
    with $FutureModifier<List<Courier>>, $StreamProvider<List<Courier>> {
  CouriersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'couriersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$couriersHash();

  @$internal
  @override
  $StreamProviderElement<List<Courier>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Courier>> create(Ref ref) {
    return couriers(ref);
  }
}

String _$couriersHash() => r'194e354457e31c3e2525f02b1743224d50ba3905';

@ProviderFor(onlinePurchaseRepository)
final onlinePurchaseRepositoryProvider = OnlinePurchaseRepositoryProvider._();

final class OnlinePurchaseRepositoryProvider
    extends
        $FunctionalProvider<
          OnlinePurchaseRepository,
          OnlinePurchaseRepository,
          OnlinePurchaseRepository
        >
    with $Provider<OnlinePurchaseRepository> {
  OnlinePurchaseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onlinePurchaseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onlinePurchaseRepositoryHash();

  @$internal
  @override
  $ProviderElement<OnlinePurchaseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnlinePurchaseRepository create(Ref ref) {
    return onlinePurchaseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnlinePurchaseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnlinePurchaseRepository>(value),
    );
  }
}

String _$onlinePurchaseRepositoryHash() =>
    r'4bacf9c2dd4261cd22c075280723d572f67d4741';

@ProviderFor(onlinePurchases)
final onlinePurchasesProvider = OnlinePurchasesProvider._();

final class OnlinePurchasesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OnlinePurchase>>,
          List<OnlinePurchase>,
          Stream<List<OnlinePurchase>>
        >
    with
        $FutureModifier<List<OnlinePurchase>>,
        $StreamProvider<List<OnlinePurchase>> {
  OnlinePurchasesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onlinePurchasesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onlinePurchasesHash();

  @$internal
  @override
  $StreamProviderElement<List<OnlinePurchase>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<OnlinePurchase>> create(Ref ref) {
    return onlinePurchases(ref);
  }
}

String _$onlinePurchasesHash() => r'be90865246ec7ab34a98181bfb3f0df58f72d218';

@ProviderFor(onlinePurchase)
final onlinePurchaseProvider = OnlinePurchaseFamily._();

final class OnlinePurchaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<OnlinePurchase?>,
          OnlinePurchase?,
          Stream<OnlinePurchase?>
        >
    with $FutureModifier<OnlinePurchase?>, $StreamProvider<OnlinePurchase?> {
  OnlinePurchaseProvider._({
    required OnlinePurchaseFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'onlinePurchaseProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$onlinePurchaseHash();

  @override
  String toString() {
    return r'onlinePurchaseProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<OnlinePurchase?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<OnlinePurchase?> create(Ref ref) {
    final argument = this.argument as String;
    return onlinePurchase(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OnlinePurchaseProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$onlinePurchaseHash() => r'18cc7f0c48ce3efebbcbfeea3ce99bbed14e3035';

final class OnlinePurchaseFamily extends $Family
    with $FunctionalFamilyOverride<Stream<OnlinePurchase?>, String> {
  OnlinePurchaseFamily._()
    : super(
        retry: null,
        name: r'onlinePurchaseProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  OnlinePurchaseProvider call(String id) =>
      OnlinePurchaseProvider._(argument: id, from: this);

  @override
  String toString() => r'onlinePurchaseProvider';
}

/// Installment-purchase plans of every credit card: the ones a purchase can
/// link as its product.

@ProviderFor(installmentPlans)
final installmentPlansProvider = InstallmentPlansProvider._();

/// Installment-purchase plans of every credit card: the ones a purchase can
/// link as its product.

final class InstallmentPlansProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Loan>>,
          List<Loan>,
          FutureOr<List<Loan>>
        >
    with $FutureModifier<List<Loan>>, $FutureProvider<List<Loan>> {
  /// Installment-purchase plans of every credit card: the ones a purchase can
  /// link as its product.
  InstallmentPlansProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'installmentPlansProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$installmentPlansHash();

  @$internal
  @override
  $FutureProviderElement<List<Loan>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Loan>> create(Ref ref) {
    return installmentPlans(ref);
  }
}

String _$installmentPlansHash() => r'ff5768a5ffe94dc2b0d9343965e56bb8dde10305';
