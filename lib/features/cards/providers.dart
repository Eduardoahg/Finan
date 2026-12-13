import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/result/result.dart';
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

/// Id of the card charges category, created when missing (cards created
/// before it existed get it when their detail opens).
@riverpod
Future<String?> cardChargesCategory(Ref ref) async =>
    switch (await ref.watch(cardRepositoryProvider).ensureChargesCategory()) {
      Ok(:final value) => value,
      Err() => null,
    };

/// Cycles of every credit card with a statement day, by account id.
@riverpod
Stream<Map<String, CardCycleView>> cardCycles(Ref ref) =>
    ref.watch(cardRepositoryProvider).watchCycles();
