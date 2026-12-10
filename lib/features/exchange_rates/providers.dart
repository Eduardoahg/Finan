import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../settings/providers.dart';
import 'data/drift_exchange_rate_repository.dart';
import 'domain/exchange_rate.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
ExchangeRateRepository exchangeRateRepository(Ref ref) => DriftExchangeRateRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<ExchangeRate>> exchangeRateHistory(Ref ref) =>
    ref.watch(exchangeRateRepositoryProvider).watchHistory();

/// Latest known rate of each currency into the base currency.
@riverpod
Stream<Map<String, int>> latestRatesToBase(Ref ref) async* {
  final base = (await ref.watch(appSettingsProvider.future)).baseCurrency;
  yield* ref.watch(exchangeRateRepositoryProvider).watchLatestToBase(base);
}
