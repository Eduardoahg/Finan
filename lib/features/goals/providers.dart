import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_goal_repository.dart';
import 'domain/goal.dart';
import 'domain/goal_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
GoalRepository goalRepository(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  return DriftGoalRepository(
    db,
    clock,
    ids,
    DriftTransactionRepository(db, clock, ids, ref.watch(counterpartyRepositoryProvider)),
  );
}

@riverpod
Stream<List<Goal>> goals(Ref ref) => ref.watch(goalRepositoryProvider).watchGoals();

@riverpod
Stream<Goal?> goal(Ref ref, String id) => ref.watch(goalRepositoryProvider).watchGoal(id);

@riverpod
Stream<List<GoalContribution>> goalContributions(Ref ref, String goalId) =>
    ref.watch(goalRepositoryProvider).watchContributions(goalId);

/// Unassigned money per account that holds a goal (may be negative).
@riverpod
Stream<Map<String, int>> unassignedByAccount(Ref ref) =>
    ref.watch(goalRepositoryProvider).watchUnassignedByAccount();
