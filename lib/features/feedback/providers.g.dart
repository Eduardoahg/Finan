// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sends anonymous reports, at most [kBugReportsPerDay] a day from this
/// device; `null` when the cloud is not configured, so the
/// screen is not offered.

@ProviderFor(bugReportRepository)
final bugReportRepositoryProvider = BugReportRepositoryProvider._();

/// Sends anonymous reports, at most [kBugReportsPerDay] a day from this
/// device; `null` when the cloud is not configured, so the
/// screen is not offered.

final class BugReportRepositoryProvider
    extends
        $FunctionalProvider<
          BugReportRepository?,
          BugReportRepository?,
          BugReportRepository?
        >
    with $Provider<BugReportRepository?> {
  /// Sends anonymous reports, at most [kBugReportsPerDay] a day from this
  /// device; `null` when the cloud is not configured, so the
  /// screen is not offered.
  BugReportRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bugReportRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bugReportRepositoryHash();

  @$internal
  @override
  $ProviderElement<BugReportRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BugReportRepository? create(Ref ref) {
    return bugReportRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BugReportRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BugReportRepository?>(value),
    );
  }
}

String _$bugReportRepositoryHash() =>
    r'00e85163e35d1c8e8e02adffd73dd5aab7768747';
