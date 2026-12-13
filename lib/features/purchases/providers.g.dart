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
    extends $FunctionalProvider<CourierRepository, CourierRepository, CourierRepository>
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
  $ProviderElement<CourierRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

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
    extends $FunctionalProvider<AsyncValue<List<Courier>>, List<Courier>, Stream<List<Courier>>>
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
  $StreamProviderElement<List<Courier>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Courier>> create(Ref ref) {
    return couriers(ref);
  }
}

String _$couriersHash() => r'194e354457e31c3e2525f02b1743224d50ba3905';
