import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/id_generator.dart';
import '../accounts/providers.dart';
import 'data/drift_savings_repository.dart';
import 'domain/interest_comparison.dart';
import 'domain/interest_engine.dart';
import 'domain/rate_schedule.dart';
import 'domain/savings_profile.dart';
import 'domain/savings_repository.dart';

part 'providers.g.dart';

/// Fixed projection horizons, in months.
const List<int> savingsProjectionHorizons = [3, 6, 12, 24];

/// Longest free projection horizon, in months.
const int kMaxProjectionMonths = 600;

@Riverpod(keepAlive: true)
SavingsRepository savingsRepository(Ref ref) => DriftSavingsRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<SavingsProfile?> savingsProfile(Ref ref, String accountId) =>
    ref.watch(savingsRepositoryProvider).watchProfile(accountId);

@riverpod
Stream<List<SavingsRate>> savingsRates(Ref ref, String accountId) =>
    ref.watch(savingsRepositoryProvider).watchRates(accountId);

@riverpod
Stream<List<SavingsProfile>> savingsProfiles(Ref ref) =>
    ref.watch(savingsRepositoryProvider).watchProfiles();

@riverpod
Stream<AccountActivity> savingsActivity(Ref ref, String accountId, String from) =>
    ref.watch(savingsRepositoryProvider).watchActivity(accountId, from: from);

/// Estimated vs. recorded interest of the last 6 months; null while loading
/// or when the account has no profile.
@riverpod
List<ComparisonRow>? interestComparison(Ref ref, String accountId) {
  final profile = ref.watch(savingsProfileProvider(accountId)).value;
  final rates = ref.watch(savingsRatesProvider(accountId)).value;
  if (profile == null || rates == null) return null;
  final today = LocalDates.format(ref.watch(clockProvider).now());
  final activity = ref
      .watch(savingsActivityProvider(accountId, InterestComparison.fromDate(today: today)))
      .value;
  if (activity == null) return null;
  return InterestComparison.lastMonths(
    activity: activity,
    rates: RateSchedule(rates),
    terms: InterestTerms.of(profile),
    today: today,
    startOn: profile.startOn,
  );
}

/// Balance projection at 3, 6, 12 and 24 months plus [customMonths] (1..600,
/// ignored when null, out of range or already in the list). The current
/// balance and today's rate stay constant; [monthlyContributionMinor] is
/// added on day 1 of each month. Empty while loading or without profile.
@riverpod
List<ProjectionRow> savingsProjection(
  Ref ref,
  String accountId,
  int monthlyContributionMinor,
  int? customMonths,
) {
  final profile = ref.watch(savingsProfileProvider(accountId)).value;
  final rates = ref.watch(savingsRatesProvider(accountId)).value;
  final balance = ref.watch(accountProvider(accountId)).value?.balanceMinor;
  if (profile == null || rates == null || balance == null) return const [];
  final today = LocalDates.format(ref.watch(clockProvider).now());
  final horizons = [...savingsProjectionHorizons];
  if (customMonths != null &&
      customMonths >= 1 &&
      customMonths <= kMaxProjectionMonths &&
      !horizons.contains(customMonths)) {
    horizons.add(customMonths);
  }
  return InterestEngine.project(
    balanceMinor: balance,
    today: today,
    horizonsMonths: horizons,
    monthlyContributionMinor: monthlyContributionMinor,
    rateBp: RateSchedule(rates).rateOn(today),
    terms: InterestTerms.of(profile),
  );
}
