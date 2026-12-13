import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'card_cycle.freezed.dart';

/// Statement dates of a card around a given day. Local midnight dates.
typedef CardCycleDates = ({DateTime lastStatementOn, DateTime nextStatementOn, DateTime? dueOn});

/// A card movement after the last statement. [amountMinor] is a positive
/// magnitude; [isCharge] is true for expenses and transfers leaving the card,
/// false for payments (transfers in, refunds).
typedef CardMovement = ({String occurredOn, int amountMinor, bool isCharge});

typedef CardCycle = ({int spentSinceStatementMinor, int dueFromStatementMinor});

/// Statement cycle of a card: dates plus amounts, ready to show.
@freezed
abstract class CardCycleView with _$CardCycleView {
  const factory CardCycleView({
    required String accountId,
    required DateTime lastStatementOn,
    required DateTime nextStatementOn,

    /// Null when the card has no payment day.
    required DateTime? dueOn,

    /// Card balance (negative = debt) including transactions up to and on
    /// [lastStatementOn].
    required int balanceAtStatementMinor,
    required int spentSinceStatementMinor,

    /// Debt of the closed statement still unpaid (never negative).
    required int dueFromStatementMinor,

    /// Minimum payment the user noted for the last statement.
    int? minPaymentMinor,
  }) = _CardCycleView;
}

/// Statement and payment dates for [today]. Days beyond the month length
/// clamp to its last day (31 in February -> 28/29).
///
/// `lastStatementOn` is the most recent cut on or before [today];
/// `dueOn` is the first payment day strictly after it.
CardCycleDates cardCycleDates({
  required int statementDay,
  required int? paymentDueDay,
  required DateTime today,
}) {
  final thisMonth = LocalDates.clampedDay(today.year, today.month, statementDay);
  final day = DateTime(today.year, today.month, today.day);
  final DateTime last;
  final DateTime next;
  if (thisMonth.isAfter(day)) {
    last = LocalDates.clampedDay(today.year, today.month - 1, statementDay);
    next = thisMonth;
  } else {
    last = thisMonth;
    next = LocalDates.clampedDay(today.year, today.month + 1, statementDay);
  }
  DateTime? due;
  if (paymentDueDay != null) {
    final sameMonth = LocalDates.clampedDay(last.year, last.month, paymentDueDay);
    due = sameMonth.isAfter(last)
        ? sameMonth
        : LocalDates.clampedDay(last.year, last.month + 1, paymentDueDay);
  }
  return (lastStatementOn: last, nextStatementOn: next, dueOn: due);
}

/// Amounts of the cycle. A movement dated on the statement day belongs to the
/// closed cycle, so only movements strictly after it count.
CardCycle computeCardCycle({
  required CardCycleDates dates,
  required int balanceAtStatementMinor,
  required List<CardMovement> sinceStatement,
}) {
  final cut = LocalDates.format(dates.lastStatementOn);
  var spent = 0;
  var paid = 0;
  for (final m in sinceStatement) {
    if (m.occurredOn.compareTo(cut) <= 0) continue;
    if (m.isCharge) {
      spent += m.amountMinor;
    } else {
      paid += m.amountMinor;
    }
  }
  final due = -balanceAtStatementMinor - paid;
  return (spentSinceStatementMinor: spent, dueFromStatementMinor: due < 0 ? 0 : due);
}
