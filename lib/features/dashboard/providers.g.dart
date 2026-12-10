// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(netWorth)
final netWorthProvider = NetWorthProvider._();

final class NetWorthProvider
    extends
        $FunctionalProvider<
          NetWorthSummary?,
          NetWorthSummary?,
          NetWorthSummary?
        >
    with $Provider<NetWorthSummary?> {
  NetWorthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'netWorthProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$netWorthHash();

  @$internal
  @override
  $ProviderElement<NetWorthSummary?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NetWorthSummary? create(Ref ref) {
    return netWorth(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NetWorthSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NetWorthSummary?>(value),
    );
  }
}

String _$netWorthHash() => r'c77032533de3ffba00dad42da1dbf9940a8455c9';

@ProviderFor(upcomingPayments)
final upcomingPaymentsProvider = UpcomingPaymentsProvider._();

final class UpcomingPaymentsProvider
    extends
        $FunctionalProvider<
          List<UpcomingPayment>,
          List<UpcomingPayment>,
          List<UpcomingPayment>
        >
    with $Provider<List<UpcomingPayment>> {
  UpcomingPaymentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingPaymentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingPaymentsHash();

  @$internal
  @override
  $ProviderElement<List<UpcomingPayment>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<UpcomingPayment> create(Ref ref) {
    return upcomingPayments(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<UpcomingPayment> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<UpcomingPayment>>(value),
    );
  }
}

String _$upcomingPaymentsHash() => r'831c7964e02a404f8b92c801761b369af9877b99';
