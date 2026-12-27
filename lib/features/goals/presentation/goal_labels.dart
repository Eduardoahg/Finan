import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_icons.dart';
import '../../../l10n/l10n.dart';
import '../domain/goal.dart';
import '../domain/goal_validator.dart';

/// Icon stored by the "Ahorro navideño" template.
const String kChristmasGoalIcon = 'christmas';

/// Money actions on a goal, as offered by the detail page.
enum GoalMoneyAction { deposit, withdraw, assign, release }

/// Spanish labels shared by the goal widgets.
extension GoalLabels on AppLocalizations {
  String contributionKindLabel(ContributionKind k) => switch (k) {
    ContributionKind.deposit => goalKindDeposit,
    ContributionKind.withdrawal => goalKindWithdrawal,
    ContributionKind.assign => goalKindAssign,
    ContributionKind.release => goalKindRelease,
  };

  /// UI text for a goal validation error key (from `GoalValidator` or the
  /// goal repository). [action] tells what an `amount` error refers to;
  /// [accountChanged]: an `account` error on an edit that moved the goal.
  String goalError(String key, {GoalMoneyAction? action, bool accountChanged = false}) =>
      switch (key) {
        'name' => goalErrorName,
        'target' => goalErrorTarget,
        'account' when action != null => goalErrorOtherAccount,
        'account' => accountChanged ? goalErrorAccountLocked : goalErrorAccount,
        'toAccount' => goalErrorOtherAccount,
        'currency' => goalErrorCurrency,
        'deadline' => goalErrorDeadline,
        'notes' => goalErrorNotes(GoalValidator.maxNotesLength),
        'amount' => switch (action) {
          GoalMoneyAction.withdraw => goalErrorWithdrawTooMuch,
          GoalMoneyAction.release => goalErrorReleaseTooMuch,
          GoalMoneyAction.assign => goalErrorAssignTooMuch,
          _ => goalErrorAmount,
        },
        'toAmount' => goalErrorToAmount,
        'fxRate' => goalErrorMissingRate,
        // The money sheet's date comes from a picker: a `date` error means
        // it falls before the goal's start.
        'date' when action != null => goalErrorDateBeforeStart,
        'date' => goalErrorDate,
        'status' => goalErrorArchived,
        _ => goalErrorGeneric,
      };
}

/// Visual helpers for goals.
abstract final class GoalVisuals {
  /// Icon of a goal without a chosen one.
  static const IconData original = Icons.flag_outlined;

  static IconData icon(Goal g) => AppIcons.of(catalogKey(g.icon), fallback: original);

  /// Key of [icon] in the catalog: the Christmas template had its own name
  /// for the party icon.
  static String? catalogKey(String? icon) => icon == kChristmasGoalIcon ? 'party' : icon;

  /// Saved share of the target, 0..100, floored. BigInt: `progress * 100`
  /// is not exact above 2^53 on the web.
  static int percent(Goal g) {
    if (g.targetMinor <= 0 || g.progressMinor <= 0) return 0;
    final p = BigInt.from(g.progressMinor) * BigInt.from(100) ~/ BigInt.from(g.targetMinor);
    return p > BigInt.from(100) ? 100 : p.toInt();
  }
}
