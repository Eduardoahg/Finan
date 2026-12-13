import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_card_repository.dart';
import 'domain/card_cycle.dart';
import 'domain/card_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
CardRepository cardRepository(Ref ref) => DriftCardRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

/// Cycle of one credit card; null without a statement day.
@riverpod
Stream<CardCycleView?> cardCycle(Ref ref, String accountId) =>
    ref.watch(cardRepositoryProvider).watchCycle(accountId);

/// Cycles of every credit card with a statement day, by account id.
@riverpod
Stream<Map<String, CardCycleView>> cardCycles(Ref ref) =>
    ref.watch(cardRepositoryProvider).watchCycles();
