import 'package:freezed_annotation/freezed_annotation.dart';

part 'goal.freezed.dart';

enum GoalStatus { active, achieved, archived }

/// [deposit]/[withdrawal] are backed by a real transfer; [assign]/[release]
/// only move money that already sits in the goal's account.
enum ContributionKind { deposit, withdrawal, assign, release }

/// A stored savings goal. Amounts are integer minor units in [currencyCode].
/// Dates are local `YYYY-MM-DD` strings.
@freezed
abstract class Goal with _$Goal {
  const factory Goal({
    required String id,
    required String name,
    required int targetMinor,
    required String currencyCode,
    required String accountId,
    required String startOn,
    String? deadline,
    required GoalStatus status,
    String? achievedOn,
    required String colorToken,
    String? icon,
    String? notes,

    /// Sum of the goal's live contributions.
    required int progressMinor,
  }) = _Goal;
}

/// One signed movement of a goal's progress: positive for deposit/assign,
/// negative for withdrawal/release.
@freezed
abstract class GoalContribution with _$GoalContribution {
  const factory GoalContribution({
    required String id,
    required String goalId,
    required ContributionKind kind,
    String? transactionId,
    required int amountMinor,
    required String occurredOn,
  }) = _GoalContribution;
}

/// Editable fields of a goal, before validation.
@freezed
abstract class GoalDraft with _$GoalDraft {
  const factory GoalDraft({
    /// Null when creating.
    String? id,
    required String name,
    required int targetMinor,
    required String currencyCode,
    required String accountId,
    required String startOn,
    String? deadline,
    @Default('slate') String colorToken,
    String? icon,
    String? notes,
  }) = _GoalDraft;
}
