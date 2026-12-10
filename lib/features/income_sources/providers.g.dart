// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(incomeSourceRepository)
final incomeSourceRepositoryProvider = IncomeSourceRepositoryProvider._();

final class IncomeSourceRepositoryProvider
    extends
        $FunctionalProvider<
          IncomeSourceRepository,
          IncomeSourceRepository,
          IncomeSourceRepository
        >
    with $Provider<IncomeSourceRepository> {
  IncomeSourceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomeSourceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomeSourceRepositoryHash();

  @$internal
  @override
  $ProviderElement<IncomeSourceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IncomeSourceRepository create(Ref ref) {
    return incomeSourceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IncomeSourceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IncomeSourceRepository>(value),
    );
  }
}

String _$incomeSourceRepositoryHash() =>
    r'8d3a159a5b1fa2b87b6758579f4ec77345befaad';

@ProviderFor(incomeSources)
final incomeSourcesProvider = IncomeSourcesFamily._();

final class IncomeSourcesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<IncomeSource>>,
          List<IncomeSource>,
          Stream<List<IncomeSource>>
        >
    with
        $FutureModifier<List<IncomeSource>>,
        $StreamProvider<List<IncomeSource>> {
  IncomeSourcesProvider._({
    required IncomeSourcesFamily super.from,
    required bool super.argument,
  }) : super(
         retry: null,
         name: r'incomeSourcesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$incomeSourcesHash();

  @override
  String toString() {
    return r'incomeSourcesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<IncomeSource>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<IncomeSource>> create(Ref ref) {
    final argument = this.argument as bool;
    return incomeSources(ref, includeArchived: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is IncomeSourcesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$incomeSourcesHash() => r'8d4a6e6600326fe3267f9136d29c494989094a57';

final class IncomeSourcesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<IncomeSource>>, bool> {
  IncomeSourcesFamily._()
    : super(
        retry: null,
        name: r'incomeSourcesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  IncomeSourcesProvider call({bool includeArchived = false}) =>
      IncomeSourcesProvider._(argument: includeArchived, from: this);

  @override
  String toString() => r'incomeSourcesProvider';
}

@ProviderFor(incomeSourcesById)
final incomeSourcesByIdProvider = IncomeSourcesByIdProvider._();

final class IncomeSourcesByIdProvider
    extends
        $FunctionalProvider<
          Map<String, IncomeSource>,
          Map<String, IncomeSource>,
          Map<String, IncomeSource>
        >
    with $Provider<Map<String, IncomeSource>> {
  IncomeSourcesByIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomeSourcesByIdProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomeSourcesByIdHash();

  @$internal
  @override
  $ProviderElement<Map<String, IncomeSource>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<String, IncomeSource> create(Ref ref) {
    return incomeSourcesById(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, IncomeSource> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, IncomeSource>>(value),
    );
  }
}

String _$incomeSourcesByIdHash() => r'b1453a5d1449f20cb513da06eeee4e5f4c3fac54';
