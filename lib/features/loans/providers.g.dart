// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loanRepository)
final loanRepositoryProvider = LoanRepositoryProvider._();

final class LoanRepositoryProvider
    extends $FunctionalProvider<LoanRepository, LoanRepository, LoanRepository>
    with $Provider<LoanRepository> {
  LoanRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loanRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loanRepositoryHash();

  @$internal
  @override
  $ProviderElement<LoanRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LoanRepository create(Ref ref) {
    return loanRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoanRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoanRepository>(value),
    );
  }
}

String _$loanRepositoryHash() => r'777e39b26cd6a0a88dd09ae4cfc001df51362656';

@ProviderFor(loans)
final loansProvider = LoansProvider._();

final class LoansProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Loan>>,
          List<Loan>,
          Stream<List<Loan>>
        >
    with $FutureModifier<List<Loan>>, $StreamProvider<List<Loan>> {
  LoansProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loansProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loansHash();

  @$internal
  @override
  $StreamProviderElement<List<Loan>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Loan>> create(Ref ref) {
    return loans(ref);
  }
}

String _$loansHash() => r'd63330e2cd0953bd09610fdedcafc0f5ccb97261';

@ProviderFor(openInstallments)
final openInstallmentsProvider = OpenInstallmentsProvider._();

final class OpenInstallmentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<(Loan, LoanInstallment)>>,
          List<(Loan, LoanInstallment)>,
          Stream<List<(Loan, LoanInstallment)>>
        >
    with
        $FutureModifier<List<(Loan, LoanInstallment)>>,
        $StreamProvider<List<(Loan, LoanInstallment)>> {
  OpenInstallmentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openInstallmentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openInstallmentsHash();

  @$internal
  @override
  $StreamProviderElement<List<(Loan, LoanInstallment)>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<(Loan, LoanInstallment)>> create(Ref ref) {
    return openInstallments(ref);
  }
}

String _$openInstallmentsHash() => r'92014698021452295b7f5e321aa9efd09ec142ea';
