import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_counterparty_repository.dart';
import 'domain/counterparty.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
CounterpartyRepository counterpartyRepository(Ref ref) => DriftCounterpartyRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<Counterparty>> counterparties(Ref ref, CounterpartyType? type) =>
    ref.watch(counterpartyRepositoryProvider).watchAll(type: type);
