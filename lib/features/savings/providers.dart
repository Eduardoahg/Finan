import 'dart:ui' show Locale;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/id_generator.dart';
import '../../l10n/app_localizations.dart';
import '../accounts/providers.dart';
import '../goals/providers.dart';
import '../recurring/providers.dart';
import 'data/drift_savings_repository.dart';
import 'data/savings_notice_sync.dart';
import 'domain/certificate_summary.dart';
import 'domain/christmas_cycle.dart';
import 'domain/interest_comparison.dart';
import 'domain/interest_engine.dart';
import 'domain/rate_schedule.dart';
import 'domain/savings_alerts.dart';
import 'domain/savings_profile.dart';
import 'domain/savings_repository.dart';
import 'presentation/savings_notice_texts_l10n.dart';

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

/// Christmas savings: net interest accrued in the cycle in effect and the
/// day it is delivered. Null while loading or without profile.
@riverpod
ChristmasEstimate? christmasCycle(Ref ref, String accountId) {
  final profile = ref.watch(savingsProfileProvider(accountId)).value;
  final rates = ref.watch(savingsRatesProvider(accountId)).value;
  final account = ref.watch(accountProvider(accountId)).value?.account;
  if (profile == null || rates == null || account == null) return null;
  final today = LocalDates.format(ref.watch(clockProvider).now());
  final deliverOn = ChristmasCycle.deliverOn(today);
  final start = ChristmasCycle.start(
    today: today,
    openingDate: LocalDates.format(account.openingDate),
  );
  if (start == null) return (netMinor: 0, deliverOn: deliverOn);
  final activity = ref.watch(savingsActivityProvider(accountId, start)).value;
  if (activity == null) return null;
  return (
    netMinor: ChristmasCycle.accruedNet(
      openingBalanceMinor: activity.openingBalanceMinor,
      changes: activity.changes,
      from: start,
      today: today,
      rates: RateSchedule(rates),
      terms: InterestTerms.of(profile),
    ),
    deliverOn: deliverOn,
  );
}

/// The certificate's term in effect, maturity and "if you cancel today".
/// Null while loading or when the account is not a certificate.
@riverpod
CertificateSummary? certificateSummary(Ref ref, String accountId) {
  final profile = ref.watch(savingsProfileProvider(accountId)).value;
  final rates = ref.watch(savingsRatesProvider(accountId)).value;
  final startOn = profile?.startOn;
  if (profile == null || rates == null || startOn == null) return null;
  final activity = ref.watch(savingsActivityProvider(accountId, startOn)).value;
  if (activity == null) return null;
  // Principal = real balance at the close of startOn.
  var principal = activity.openingBalanceMinor;
  for (final c in activity.changes) {
    if (c.date == startOn) principal += c.deltaMinor;
  }
  return CertificateSummary.of(
    profile: profile,
    principalMinor: principal,
    rates: RateSchedule(rates),
    today: LocalDates.format(ref.watch(clockProvider).now()),
  );
}

/// Pushes goal and certificate notices to the hub. `RecurringRunner` calls
/// it on start/resume and whenever goals, profiles or accounts change.
@Riverpod(keepAlive: true)
SavingsNoticeSync savingsNoticeSync(Ref ref) => SavingsNoticeSync(
  ref.watch(goalRepositoryProvider),
  ref.watch(savingsRepositoryProvider),
  ref.watch(accountRepositoryProvider),
  ref.watch(clockProvider),
  ref.watch(noticeHubProvider),
  () => L10nSavingsNoticeTexts(lookupAppLocalizations(const Locale('es'))),
);

/// Goal and certificate alerts for Inicio, relative to the clock's today.
/// Archived accounts are left out.
@riverpod
List<SavingsAlert> savingsAlerts(Ref ref) {
  final goals = ref.watch(goalsProvider).value ?? const [];
  final profiles = ref.watch(savingsProfilesProvider).value ?? const [];
  final accounts = ref.watch(accountsProvider()).value ?? const [];
  final byId = {for (final a in accounts) a.account.id: a.account};
  return SavingsAlerts.select(
    goals: goals,
    certificates: [
      for (final p in profiles)
        if (byId[p.accountId] case final account?) (account, p),
    ],
    today: LocalDates.format(ref.watch(clockProvider).now()),
  );
}
