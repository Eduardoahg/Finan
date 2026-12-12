import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import '../savings/domain/interest_engine.dart';
import '../savings/domain/rate_schedule.dart';
import '../savings/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_goal_repository.dart';
import 'domain/goal.dart';
import 'domain/goal_pace.dart';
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

/// Pace of an active goal, computed here (not in `build`): the interest
/// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
/// or when the goal is not active.
@riverpod
GoalPaceView? goalPace(Ref ref, String goalId) {
  final goal = ref.watch(goalProvider(goalId)).value;
  final contributions = ref.watch(goalContributionsProvider(goalId)).value;
  if (goal == null || contributions == null || goal.status != GoalStatus.active) return null;
  final profile = ref.watch(savingsProfileProvider(goal.accountId)).value;
  final rates = ref.watch(savingsRatesProvider(goal.accountId)).value;
  final today = LocalDates.format(ref.watch(clockProvider).now());
  return GoalPaceView.of(
    goal,
    contributions,
    today,
    rateBp: rates == null ? 0 : RateSchedule(rates).rateOn(today),
    terms: profile == null ? null : InterestTerms.of(profile),
  );
}
