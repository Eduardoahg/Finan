import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/utils/clock.dart';
import '../accounts/providers.dart';
import '../cards/providers.dart';
import '../exchange_rates/providers.dart';
import '../settings/providers.dart';
import 'domain/net_worth.dart';

part 'providers.g.dart';

@riverpod
NetWorthSummary? netWorth(Ref ref) {
  final accounts = ref
      .watch(accountsProvider(includeArchived: true, includeLoanAccounts: true))
      .value;
  final settings = ref.watch(appSettingsProvider).value;
  final rates = ref.watch(latestRatesToBaseProvider).value;
  if (accounts == null || settings == null || rates == null) return null;
  return NetWorthSummary.compute(
    accounts: accounts,
    baseCurrency: settings.baseCurrency,
    ratesToBase: rates,
  );
}

@riverpod
List<UpcomingPayment> upcomingPayments(Ref ref) {
  final accounts = ref.watch(accountsProvider()).value ?? const [];
  final cycles = ref.watch(cardCyclesProvider).value ?? const {};
  return upcomingCardPayments(accounts, cycles, ref.watch(clockProvider).now());
}
