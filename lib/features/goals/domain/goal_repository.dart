import '../../../core/result/result.dart';
import 'goal.dart';

/// Savings goals and their contributions. Deposits and withdrawals write a
/// linked transfer in the same DB transaction; assign/release only move
/// money that already sits in the goal's account.
abstract interface class GoalRepository {
  /// Every live goal (any status) with its progress.
  Stream<List<Goal>> watchGoals();

  Stream<Goal?> watchGoal(String id);

  /// Live contributions of [goalId], newest first.
  Stream<List<GoalContribution>> watchContributions(String goalId);

  /// Per account that holds a live goal: balance − Σ progress of its
  /// non-archived goals. May be negative (spending is never blocked).
  Stream<Map<String, int>> watchUnassignedByAccount();

  /// Creates ([GoalDraft.id] null) or edits a goal.
  Future<Result<Goal>> save(GoalDraft d);

  /// Archiving keeps the goal out of the assigned totals and the alerts;
  /// unarchiving recomputes active/achieved from its progress.
  Future<Result<void>> setArchived(String id, {required bool archived});

  /// Soft-deletes the goal and its contributions. Their transfers stay as
  /// ordinary, editable transfers.
  Future<Result<void>> delete(String id);

  /// Transfer from [fromAccountId] into the goal's account plus a `deposit`.
  /// [amountMinor] is in the source account's currency; [toAmountMinor] is
  /// what reaches the goal's account when the currencies differ. [fxRateE8]
  /// is the source currency → base rate (last known if null). Returns the
  /// contribution id.
  Future<Result<String>> deposit(
    String goalId, {
    required String fromAccountId,
    required int amountMinor,
    int? toAmountMinor,
    required String occurredOn,
    int? fxRateE8,
  });

  /// Transfer from the goal's account to [toAccountId] plus a `withdrawal`.
  /// [amountMinor] is in the goal's currency and cannot exceed its progress.
  Future<Result<String>> withdraw(
    String goalId, {
    required String toAccountId,
    required int amountMinor,
    int? toAmountMinor,
    required String occurredOn,
    int? fxRateE8,
  });

  /// Assigns money already in the account, up to its unassigned amount.
  Future<Result<String>> assign(String goalId, int amountMinor, String occurredOn);

  /// Releases up to the goal's progress back to unassigned.
  Future<Result<String>> release(String goalId, int amountMinor, String occurredOn);

  /// Soft-deletes the contribution and, for deposit/withdrawal, its transfer.
  Future<Result<void>> deleteContribution(String contributionId);
}
