// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(savingsRepository)
final savingsRepositoryProvider = SavingsRepositoryProvider._();

final class SavingsRepositoryProvider
    extends
        $FunctionalProvider<
          SavingsRepository,
          SavingsRepository,
          SavingsRepository
        >
    with $Provider<SavingsRepository> {
  SavingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SavingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavingsRepository create(Ref ref) {
    return savingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavingsRepository>(value),
    );
  }
}

String _$savingsRepositoryHash() => r'1dc7e8f3249042fc149065221fcf5e96a89e89c6';

@ProviderFor(savingsProfile)
final savingsProfileProvider = SavingsProfileFamily._();

final class SavingsProfileProvider
    extends
        $FunctionalProvider<
          AsyncValue<SavingsProfile?>,
          SavingsProfile?,
          Stream<SavingsProfile?>
        >
    with $FutureModifier<SavingsProfile?>, $StreamProvider<SavingsProfile?> {
  SavingsProfileProvider._({
    required SavingsProfileFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'savingsProfileProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$savingsProfileHash();

  @override
  String toString() {
    return r'savingsProfileProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SavingsProfile?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SavingsProfile?> create(Ref ref) {
    final argument = this.argument as String;
    return savingsProfile(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SavingsProfileProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$savingsProfileHash() => r'96346d23269ef71f245f17f6cba9a08177ccd804';

final class SavingsProfileFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SavingsProfile?>, String> {
  SavingsProfileFamily._()
    : super(
        retry: null,
        name: r'savingsProfileProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SavingsProfileProvider call(String accountId) =>
      SavingsProfileProvider._(argument: accountId, from: this);

  @override
  String toString() => r'savingsProfileProvider';
}

@ProviderFor(savingsRates)
final savingsRatesProvider = SavingsRatesFamily._();

final class SavingsRatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SavingsRate>>,
          List<SavingsRate>,
          Stream<List<SavingsRate>>
        >
    with
        $FutureModifier<List<SavingsRate>>,
        $StreamProvider<List<SavingsRate>> {
  SavingsRatesProvider._({
    required SavingsRatesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'savingsRatesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$savingsRatesHash();

  @override
  String toString() {
    return r'savingsRatesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<SavingsRate>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SavingsRate>> create(Ref ref) {
    final argument = this.argument as String;
    return savingsRates(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SavingsRatesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$savingsRatesHash() => r'f1c0ac9492bb000fd987b27ccb34e1f06e8a4b46';

final class SavingsRatesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<SavingsRate>>, String> {
  SavingsRatesFamily._()
    : super(
        retry: null,
        name: r'savingsRatesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SavingsRatesProvider call(String accountId) =>
      SavingsRatesProvider._(argument: accountId, from: this);

  @override
  String toString() => r'savingsRatesProvider';
}

@ProviderFor(savingsProfiles)
final savingsProfilesProvider = SavingsProfilesProvider._();

final class SavingsProfilesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SavingsProfile>>,
          List<SavingsProfile>,
          Stream<List<SavingsProfile>>
        >
    with
        $FutureModifier<List<SavingsProfile>>,
        $StreamProvider<List<SavingsProfile>> {
  SavingsProfilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savingsProfilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savingsProfilesHash();

  @$internal
  @override
  $StreamProviderElement<List<SavingsProfile>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SavingsProfile>> create(Ref ref) {
    return savingsProfiles(ref);
  }
}

String _$savingsProfilesHash() => r'eed89031f6bc320d45b8a0fadb7e2fa7bbe4cd91';

@ProviderFor(savingsActivity)
final savingsActivityProvider = SavingsActivityFamily._();

final class SavingsActivityProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccountActivity>,
          AccountActivity,
          Stream<AccountActivity>
        >
    with $FutureModifier<AccountActivity>, $StreamProvider<AccountActivity> {
  SavingsActivityProvider._({
    required SavingsActivityFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'savingsActivityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$savingsActivityHash();

  @override
  String toString() {
    return r'savingsActivityProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<AccountActivity> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AccountActivity> create(Ref ref) {
    final argument = this.argument as (String, String);
    return savingsActivity(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is SavingsActivityProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$savingsActivityHash() => r'e6c4522416fa5dc06e7885e7a534409df3edd6c3';

final class SavingsActivityFamily extends $Family
    with $FunctionalFamilyOverride<Stream<AccountActivity>, (String, String)> {
  SavingsActivityFamily._()
    : super(
        retry: null,
        name: r'savingsActivityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SavingsActivityProvider call(String accountId, String from) =>
      SavingsActivityProvider._(argument: (accountId, from), from: this);

  @override
  String toString() => r'savingsActivityProvider';
}

/// Estimated vs. recorded interest of the last 6 months; null while loading
/// or when the account has no profile.

@ProviderFor(interestComparison)
final interestComparisonProvider = InterestComparisonFamily._();

/// Estimated vs. recorded interest of the last 6 months; null while loading
/// or when the account has no profile.

final class InterestComparisonProvider
    extends
        $FunctionalProvider<
          List<ComparisonRow>?,
          List<ComparisonRow>?,
          List<ComparisonRow>?
        >
    with $Provider<List<ComparisonRow>?> {
  /// Estimated vs. recorded interest of the last 6 months; null while loading
  /// or when the account has no profile.
  InterestComparisonProvider._({
    required InterestComparisonFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'interestComparisonProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$interestComparisonHash();

  @override
  String toString() {
    return r'interestComparisonProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<ComparisonRow>?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ComparisonRow>? create(Ref ref) {
    final argument = this.argument as String;
    return interestComparison(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ComparisonRow>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ComparisonRow>?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is InterestComparisonProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$interestComparisonHash() =>
    r'86f641630060b5a7b2ab76e88f6536fbc5f83486';

/// Estimated vs. recorded interest of the last 6 months; null while loading
/// or when the account has no profile.

final class InterestComparisonFamily extends $Family
    with $FunctionalFamilyOverride<List<ComparisonRow>?, String> {
  InterestComparisonFamily._()
    : super(
        retry: null,
        name: r'interestComparisonProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Estimated vs. recorded interest of the last 6 months; null while loading
  /// or when the account has no profile.

  InterestComparisonProvider call(String accountId) =>
      InterestComparisonProvider._(argument: accountId, from: this);

  @override
  String toString() => r'interestComparisonProvider';
}

/// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
/// ignored when null, out of range or already in the list). The current
/// balance and today's rate stay constant; [monthlyContributionMinor] is
/// added on day 1 of each month. Empty while loading or without profile.

@ProviderFor(savingsProjection)
final savingsProjectionProvider = SavingsProjectionFamily._();

/// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
/// ignored when null, out of range or already in the list). The current
/// balance and today's rate stay constant; [monthlyContributionMinor] is
/// added on day 1 of each month. Empty while loading or without profile.

final class SavingsProjectionProvider
    extends
        $FunctionalProvider<
          List<ProjectionRow>,
          List<ProjectionRow>,
          List<ProjectionRow>
        >
    with $Provider<List<ProjectionRow>> {
  /// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
  /// ignored when null, out of range or already in the list). The current
  /// balance and today's rate stay constant; [monthlyContributionMinor] is
  /// added on day 1 of each month. Empty while loading or without profile.
  SavingsProjectionProvider._({
    required SavingsProjectionFamily super.from,
    required (String, int, int?) super.argument,
  }) : super(
         retry: null,
         name: r'savingsProjectionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$savingsProjectionHash();

  @override
  String toString() {
    return r'savingsProjectionProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $ProviderElement<List<ProjectionRow>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ProjectionRow> create(Ref ref) {
    final argument = this.argument as (String, int, int?);
    return savingsProjection(ref, argument.$1, argument.$2, argument.$3);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ProjectionRow> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ProjectionRow>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SavingsProjectionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$savingsProjectionHash() => r'33815c6cd1d9d0ced4946ac29c378307d95deb7e';

/// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
/// ignored when null, out of range or already in the list). The current
/// balance and today's rate stay constant; [monthlyContributionMinor] is
/// added on day 1 of each month. Empty while loading or without profile.

final class SavingsProjectionFamily extends $Family
    with $FunctionalFamilyOverride<List<ProjectionRow>, (String, int, int?)> {
  SavingsProjectionFamily._()
    : super(
        retry: null,
        name: r'savingsProjectionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
  /// ignored when null, out of range or already in the list). The current
  /// balance and today's rate stay constant; [monthlyContributionMinor] is
  /// added on day 1 of each month. Empty while loading or without profile.

  SavingsProjectionProvider call(
    String accountId,
    int monthlyContributionMinor,
    int? customMonths,
  ) => SavingsProjectionProvider._(
    argument: (accountId, monthlyContributionMinor, customMonths),
    from: this,
  );

  @override
  String toString() => r'savingsProjectionProvider';
}

/// Christmas savings: net interest accrued in the cycle in effect and the
/// day it is delivered. Null while loading or without profile.

@ProviderFor(christmasCycle)
final christmasCycleProvider = ChristmasCycleFamily._();

/// Christmas savings: net interest accrued in the cycle in effect and the
/// day it is delivered. Null while loading or without profile.

final class ChristmasCycleProvider
    extends
        $FunctionalProvider<
          ChristmasEstimate?,
          ChristmasEstimate?,
          ChristmasEstimate?
        >
    with $Provider<ChristmasEstimate?> {
  /// Christmas savings: net interest accrued in the cycle in effect and the
  /// day it is delivered. Null while loading or without profile.
  ChristmasCycleProvider._({
    required ChristmasCycleFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'christmasCycleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$christmasCycleHash();

  @override
  String toString() {
    return r'christmasCycleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ChristmasEstimate?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ChristmasEstimate? create(Ref ref) {
    final argument = this.argument as String;
    return christmasCycle(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChristmasEstimate? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChristmasEstimate?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ChristmasCycleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$christmasCycleHash() => r'4747603a4baafb0137c740612cb7bef03e55e466';

/// Christmas savings: net interest accrued in the cycle in effect and the
/// day it is delivered. Null while loading or without profile.

final class ChristmasCycleFamily extends $Family
    with $FunctionalFamilyOverride<ChristmasEstimate?, String> {
  ChristmasCycleFamily._()
    : super(
        retry: null,
        name: r'christmasCycleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Christmas savings: net interest accrued in the cycle in effect and the
  /// day it is delivered. Null while loading or without profile.

  ChristmasCycleProvider call(String accountId) =>
      ChristmasCycleProvider._(argument: accountId, from: this);

  @override
  String toString() => r'christmasCycleProvider';
}

/// The certificate's term in effect, maturity and "if you cancel today".
/// Null while loading or when the account is not a certificate.

@ProviderFor(certificateSummary)
final certificateSummaryProvider = CertificateSummaryFamily._();

/// The certificate's term in effect, maturity and "if you cancel today".
/// Null while loading or when the account is not a certificate.

final class CertificateSummaryProvider
    extends
        $FunctionalProvider<
          CertificateSummary?,
          CertificateSummary?,
          CertificateSummary?
        >
    with $Provider<CertificateSummary?> {
  /// The certificate's term in effect, maturity and "if you cancel today".
  /// Null while loading or when the account is not a certificate.
  CertificateSummaryProvider._({
    required CertificateSummaryFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'certificateSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$certificateSummaryHash();

  @override
  String toString() {
    return r'certificateSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<CertificateSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CertificateSummary? create(Ref ref) {
    final argument = this.argument as String;
    return certificateSummary(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CertificateSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CertificateSummary?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CertificateSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$certificateSummaryHash() =>
    r'0d11f25f8f6ae4549c1fdc95300e44743e99872b';

/// The certificate's term in effect, maturity and "if you cancel today".
/// Null while loading or when the account is not a certificate.

final class CertificateSummaryFamily extends $Family
    with $FunctionalFamilyOverride<CertificateSummary?, String> {
  CertificateSummaryFamily._()
    : super(
        retry: null,
        name: r'certificateSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The certificate's term in effect, maturity and "if you cancel today".
  /// Null while loading or when the account is not a certificate.

  CertificateSummaryProvider call(String accountId) =>
      CertificateSummaryProvider._(argument: accountId, from: this);

  @override
  String toString() => r'certificateSummaryProvider';
}

/// Pushes goal and certificate notices to the hub. `RecurringRunner` calls
/// it on start/resume and whenever goals, profiles or accounts change.

@ProviderFor(savingsNoticeSync)
final savingsNoticeSyncProvider = SavingsNoticeSyncProvider._();

/// Pushes goal and certificate notices to the hub. `RecurringRunner` calls
/// it on start/resume and whenever goals, profiles or accounts change.

final class SavingsNoticeSyncProvider
    extends
        $FunctionalProvider<
          SavingsNoticeSync,
          SavingsNoticeSync,
          SavingsNoticeSync
        >
    with $Provider<SavingsNoticeSync> {
  /// Pushes goal and certificate notices to the hub. `RecurringRunner` calls
  /// it on start/resume and whenever goals, profiles or accounts change.
  SavingsNoticeSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savingsNoticeSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savingsNoticeSyncHash();

  @$internal
  @override
  $ProviderElement<SavingsNoticeSync> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavingsNoticeSync create(Ref ref) {
    return savingsNoticeSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavingsNoticeSync value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavingsNoticeSync>(value),
    );
  }
}

String _$savingsNoticeSyncHash() => r'e922a03ebb30311442fe3d32e9cad90354cb24ea';

/// Goal and certificate alerts for Inicio, relative to the clock's today.
/// Archived accounts are left out.

@ProviderFor(savingsAlerts)
final savingsAlertsProvider = SavingsAlertsProvider._();

/// Goal and certificate alerts for Inicio, relative to the clock's today.
/// Archived accounts are left out.

final class SavingsAlertsProvider
    extends
        $FunctionalProvider<
          List<SavingsAlert>,
          List<SavingsAlert>,
          List<SavingsAlert>
        >
    with $Provider<List<SavingsAlert>> {
  /// Goal and certificate alerts for Inicio, relative to the clock's today.
  /// Archived accounts are left out.
  SavingsAlertsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savingsAlertsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savingsAlertsHash();

  @$internal
  @override
  $ProviderElement<List<SavingsAlert>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<SavingsAlert> create(Ref ref) {
    return savingsAlerts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SavingsAlert> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SavingsAlert>>(value),
    );
  }
}

String _$savingsAlertsHash() => r'e9a005bcdfc773b61e064e8f3f0c35c4027efdec';
