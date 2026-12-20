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

/// Pushes loan and card notices to the hub. `RecurringRunner` calls it on
/// start/resume and whenever the open installments or the accounts change
/// (every loan create/update/delete and payment changes one of them).

@ProviderFor(loanNoticeSync)
final loanNoticeSyncProvider = LoanNoticeSyncProvider._();

/// Pushes loan and card notices to the hub. `RecurringRunner` calls it on
/// start/resume and whenever the open installments or the accounts change
/// (every loan create/update/delete and payment changes one of them).

final class LoanNoticeSyncProvider
    extends $FunctionalProvider<LoanNoticeSync, LoanNoticeSync, LoanNoticeSync>
    with $Provider<LoanNoticeSync> {
  /// Pushes loan and card notices to the hub. `RecurringRunner` calls it on
  /// start/resume and whenever the open installments or the accounts change
  /// (every loan create/update/delete and payment changes one of them).
  LoanNoticeSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loanNoticeSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loanNoticeSyncHash();

  @$internal
  @override
  $ProviderElement<LoanNoticeSync> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LoanNoticeSync create(Ref ref) {
    return loanNoticeSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoanNoticeSync value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoanNoticeSync>(value),
    );
  }
}

String _$loanNoticeSyncHash() => r'6a31ed41e3d00aedfb43b8a20de7a183a36f9da5';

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

@ProviderFor(loan)
final loanProvider = LoanFamily._();

final class LoanProvider
    extends $FunctionalProvider<AsyncValue<Loan?>, Loan?, Stream<Loan?>>
    with $FutureModifier<Loan?>, $StreamProvider<Loan?> {
  LoanProvider._({
    required LoanFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanHash();

  @override
  String toString() {
    return r'loanProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Loan?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Loan?> create(Ref ref) {
    final argument = this.argument as String;
    return loan(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanHash() => r'354eebad13d5070060707a13fcdd84607586528a';

final class LoanFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Loan?>, String> {
  LoanFamily._()
    : super(
        retry: null,
        name: r'loanProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanProvider call(String id) => LoanProvider._(argument: id, from: this);

  @override
  String toString() => r'loanProvider';
}

/// Card plans (any status) collected by the card [cardAccountId]; they only
/// show inside that card, never in the Loans list.

@ProviderFor(cardPlans)
final cardPlansProvider = CardPlansFamily._();

/// Card plans (any status) collected by the card [cardAccountId]; they only
/// show inside that card, never in the Loans list.

final class CardPlansProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Loan>>,
          List<Loan>,
          Stream<List<Loan>>
        >
    with $FutureModifier<List<Loan>>, $StreamProvider<List<Loan>> {
  /// Card plans (any status) collected by the card [cardAccountId]; they only
  /// show inside that card, never in the Loans list.
  CardPlansProvider._({
    required CardPlansFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cardPlansProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cardPlansHash();

  @override
  String toString() {
    return r'cardPlansProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Loan>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Loan>> create(Ref ref) {
    final argument = this.argument as String;
    return cardPlans(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CardPlansProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cardPlansHash() => r'12fc5ce284f4ca5fe7d69c3d8d3e72491fdf9088';

/// Card plans (any status) collected by the card [cardAccountId]; they only
/// show inside that card, never in the Loans list.

final class CardPlansFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Loan>>, String> {
  CardPlansFamily._()
    : super(
        retry: null,
        name: r'cardPlansProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Card plans (any status) collected by the card [cardAccountId]; they only
  /// show inside that card, never in the Loans list.

  CardPlansProvider call(String cardAccountId) =>
      CardPlansProvider._(argument: cardAccountId, from: this);

  @override
  String toString() => r'cardPlansProvider';
}

@ProviderFor(loanInstallments)
final loanInstallmentsProvider = LoanInstallmentsFamily._();

final class LoanInstallmentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LoanInstallment>>,
          List<LoanInstallment>,
          Stream<List<LoanInstallment>>
        >
    with
        $FutureModifier<List<LoanInstallment>>,
        $StreamProvider<List<LoanInstallment>> {
  LoanInstallmentsProvider._({
    required LoanInstallmentsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanInstallmentsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanInstallmentsHash();

  @override
  String toString() {
    return r'loanInstallmentsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LoanInstallment>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LoanInstallment>> create(Ref ref) {
    final argument = this.argument as String;
    return loanInstallments(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanInstallmentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanInstallmentsHash() => r'4d6393f30d824b569377ddd4784756e33b89a591';

final class LoanInstallmentsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LoanInstallment>>, String> {
  LoanInstallmentsFamily._()
    : super(
        retry: null,
        name: r'loanInstallmentsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanInstallmentsProvider call(String loanId) =>
      LoanInstallmentsProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanInstallmentsProvider';
}

@ProviderFor(loanPayments)
final loanPaymentsProvider = LoanPaymentsFamily._();

final class LoanPaymentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LoanPayment>>,
          List<LoanPayment>,
          Stream<List<LoanPayment>>
        >
    with
        $FutureModifier<List<LoanPayment>>,
        $StreamProvider<List<LoanPayment>> {
  LoanPaymentsProvider._({
    required LoanPaymentsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanPaymentsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanPaymentsHash();

  @override
  String toString() {
    return r'loanPaymentsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LoanPayment>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LoanPayment>> create(Ref ref) {
    final argument = this.argument as String;
    return loanPayments(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanPaymentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanPaymentsHash() => r'ee273ab5152abac1ede7830b04d2a74aaafedada';

final class LoanPaymentsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LoanPayment>>, String> {
  LoanPaymentsFamily._()
    : super(
        retry: null,
        name: r'loanPaymentsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanPaymentsProvider call(String loanId) =>
      LoanPaymentsProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanPaymentsProvider';
}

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

/// Σ parts of the installment payments of every loan, by installment id.

@ProviderFor(recordedInstallmentParts)
final recordedInstallmentPartsProvider = RecordedInstallmentPartsProvider._();

/// Σ parts of the installment payments of every loan, by installment id.

final class RecordedInstallmentPartsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, SplitParts>>,
          Map<String, SplitParts>,
          Stream<Map<String, SplitParts>>
        >
    with
        $FutureModifier<Map<String, SplitParts>>,
        $StreamProvider<Map<String, SplitParts>> {
  /// Σ parts of the installment payments of every loan, by installment id.
  RecordedInstallmentPartsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordedInstallmentPartsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordedInstallmentPartsHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, SplitParts>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, SplitParts>> create(Ref ref) {
    return recordedInstallmentParts(ref);
  }
}

String _$recordedInstallmentPartsHash() =>
    r'ded0e37726c4d97297e57ca6cc10a0106ea65442';

/// Due alerts for Inicio, relative to the clock's today.

@ProviderFor(loanDueAlerts)
final loanDueAlertsProvider = LoanDueAlertsProvider._();

/// Due alerts for Inicio, relative to the clock's today.

final class LoanDueAlertsProvider
    extends
        $FunctionalProvider<
          List<LoanDueAlert>,
          List<LoanDueAlert>,
          List<LoanDueAlert>
        >
    with $Provider<List<LoanDueAlert>> {
  /// Due alerts for Inicio, relative to the clock's today.
  LoanDueAlertsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loanDueAlertsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loanDueAlertsHash();

  @$internal
  @override
  $ProviderElement<List<LoanDueAlert>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<LoanDueAlert> create(Ref ref) {
    return loanDueAlerts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LoanDueAlert> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LoanDueAlert>>(value),
    );
  }
}

String _$loanDueAlertsHash() => r'84bc202425e2e33c1c521cb0139fadf389c7bc76';

/// Data of the payment sheets; null while loading or without payment account.

@ProviderFor(loanPaymentContext)
final loanPaymentContextProvider = LoanPaymentContextFamily._();

/// Data of the payment sheets; null while loading or without payment account.

final class LoanPaymentContextProvider
    extends
        $FunctionalProvider<
          LoanPaymentContext?,
          LoanPaymentContext?,
          LoanPaymentContext?
        >
    with $Provider<LoanPaymentContext?> {
  /// Data of the payment sheets; null while loading or without payment account.
  LoanPaymentContextProvider._({
    required LoanPaymentContextFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanPaymentContextProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanPaymentContextHash();

  @override
  String toString() {
    return r'loanPaymentContextProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<LoanPaymentContext?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LoanPaymentContext? create(Ref ref) {
    final argument = this.argument as String;
    return loanPaymentContext(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoanPaymentContext? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoanPaymentContext?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LoanPaymentContextProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanPaymentContextHash() =>
    r'832f2d1cad057396d395a3b14e44c51bd010e5f4';

/// Data of the payment sheets; null while loading or without payment account.

final class LoanPaymentContextFamily extends $Family
    with $FunctionalFamilyOverride<LoanPaymentContext?, String> {
  LoanPaymentContextFamily._()
    : super(
        retry: null,
        name: r'loanPaymentContextProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Data of the payment sheets; null while loading or without payment account.

  LoanPaymentContextProvider call(String loanId) =>
      LoanPaymentContextProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanPaymentContextProvider';
}

/// Σ live guarantees of active loans, by savings account id (account currency).

@ProviderFor(committedByAccount)
final committedByAccountProvider = CommittedByAccountProvider._();

/// Σ live guarantees of active loans, by savings account id (account currency).

final class CommittedByAccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Σ live guarantees of active loans, by savings account id (account currency).
  CommittedByAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'committedByAccountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$committedByAccountHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    return committedByAccount(ref);
  }
}

String _$committedByAccountHash() =>
    r'372b0a23bec2a8646ac2e62e5e6e04b3278f063d';

@ProviderFor(loanRateChanges)
final loanRateChangesProvider = LoanRateChangesFamily._();

final class LoanRateChangesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LoanRateChange>>,
          List<LoanRateChange>,
          Stream<List<LoanRateChange>>
        >
    with
        $FutureModifier<List<LoanRateChange>>,
        $StreamProvider<List<LoanRateChange>> {
  LoanRateChangesProvider._({
    required LoanRateChangesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanRateChangesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanRateChangesHash();

  @override
  String toString() {
    return r'loanRateChangesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LoanRateChange>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LoanRateChange>> create(Ref ref) {
    final argument = this.argument as String;
    return loanRateChanges(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanRateChangesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanRateChangesHash() => r'596650f4218bbad139a6835e450e527b991911ad';

final class LoanRateChangesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LoanRateChange>>, String> {
  LoanRateChangesFamily._()
    : super(
        retry: null,
        name: r'loanRateChangesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanRateChangesProvider call(String loanId) =>
      LoanRateChangesProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanRateChangesProvider';
}

/// Late fees already charged per installment id, so a new proposal only asks
/// for what is not charged yet.

@ProviderFor(chargedLateFees)
final chargedLateFeesProvider = ChargedLateFeesFamily._();

/// Late fees already charged per installment id, so a new proposal only asks
/// for what is not charged yet.

final class ChargedLateFeesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Late fees already charged per installment id, so a new proposal only asks
  /// for what is not charged yet.
  ChargedLateFeesProvider._({
    required ChargedLateFeesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chargedLateFeesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chargedLateFeesHash();

  @override
  String toString() {
    return r'chargedLateFeesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    final argument = this.argument as String;
    return chargedLateFees(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ChargedLateFeesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chargedLateFeesHash() => r'1754d84d1d7f1909bea60d4678d3060ddff9dd3e';

/// Late fees already charged per installment id, so a new proposal only asks
/// for what is not charged yet.

final class ChargedLateFeesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Map<String, int>>, String> {
  ChargedLateFeesFamily._()
    : super(
        retry: null,
        name: r'chargedLateFeesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Late fees already charged per installment id, so a new proposal only asks
  /// for what is not charged yet.

  ChargedLateFeesProvider call(String loanId) =>
      ChargedLateFeesProvider._(argument: loanId, from: this);

  @override
  String toString() => r'chargedLateFeesProvider';
}

@ProviderFor(loanInsurances)
final loanInsurancesProvider = LoanInsurancesFamily._();

final class LoanInsurancesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LoanInsurance>>,
          List<LoanInsurance>,
          Stream<List<LoanInsurance>>
        >
    with
        $FutureModifier<List<LoanInsurance>>,
        $StreamProvider<List<LoanInsurance>> {
  LoanInsurancesProvider._({
    required LoanInsurancesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanInsurancesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanInsurancesHash();

  @override
  String toString() {
    return r'loanInsurancesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LoanInsurance>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LoanInsurance>> create(Ref ref) {
    final argument = this.argument as String;
    return loanInsurances(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanInsurancesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanInsurancesHash() => r'd1eda22d5e4779f18e9ba636f6d8ef51899e3c18';

final class LoanInsurancesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LoanInsurance>>, String> {
  LoanInsurancesFamily._()
    : super(
        retry: null,
        name: r'loanInsurancesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanInsurancesProvider call(String loanId) =>
      LoanInsurancesProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanInsurancesProvider';
}

@ProviderFor(loanGuarantees)
final loanGuaranteesProvider = LoanGuaranteesFamily._();

final class LoanGuaranteesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LoanGuarantee>>,
          List<LoanGuarantee>,
          Stream<List<LoanGuarantee>>
        >
    with
        $FutureModifier<List<LoanGuarantee>>,
        $StreamProvider<List<LoanGuarantee>> {
  LoanGuaranteesProvider._({
    required LoanGuaranteesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'loanGuaranteesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loanGuaranteesHash();

  @override
  String toString() {
    return r'loanGuaranteesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LoanGuarantee>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LoanGuarantee>> create(Ref ref) {
    final argument = this.argument as String;
    return loanGuarantees(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoanGuaranteesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loanGuaranteesHash() => r'9c0c912ea534419d12fe32a825487b2114cf1a1b';

final class LoanGuaranteesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LoanGuarantee>>, String> {
  LoanGuaranteesFamily._()
    : super(
        retry: null,
        name: r'loanGuaranteesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoanGuaranteesProvider call(String loanId) =>
      LoanGuaranteesProvider._(argument: loanId, from: this);

  @override
  String toString() => r'loanGuaranteesProvider';
}

/// Names of the active loans that pledge [accountId], for its detail page.

@ProviderFor(guaranteeLoanNames)
final guaranteeLoanNamesProvider = GuaranteeLoanNamesFamily._();

/// Names of the active loans that pledge [accountId], for its detail page.

final class GuaranteeLoanNamesProvider
    extends $FunctionalProvider<List<String>, List<String>, List<String>>
    with $Provider<List<String>> {
  /// Names of the active loans that pledge [accountId], for its detail page.
  GuaranteeLoanNamesProvider._({
    required GuaranteeLoanNamesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'guaranteeLoanNamesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$guaranteeLoanNamesHash();

  @override
  String toString() {
    return r'guaranteeLoanNamesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<String> create(Ref ref) {
    final argument = this.argument as String;
    return guaranteeLoanNames(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GuaranteeLoanNamesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$guaranteeLoanNamesHash() =>
    r'8059db4d02c824eeb58bd3328d26bdc705bb94a5';

/// Names of the active loans that pledge [accountId], for its detail page.

final class GuaranteeLoanNamesFamily extends $Family
    with $FunctionalFamilyOverride<List<String>, String> {
  GuaranteeLoanNamesFamily._()
    : super(
        retry: null,
        name: r'guaranteeLoanNamesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Names of the active loans that pledge [accountId], for its detail page.

  GuaranteeLoanNamesProvider call(String accountId) =>
      GuaranteeLoanNamesProvider._(argument: accountId, from: this);

  @override
  String toString() => r'guaranteeLoanNamesProvider';
}
