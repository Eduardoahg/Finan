import '../../../core/utils/dates.dart';
import '../../accounts/domain/account.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'pending_occurrence.dart';
import 'recurring_rule.dart';
import 'schedule.dart';
import 'scheduled_movement.dart';

class ProjectionAccount {
  const ProjectionAccount({
    required this.currencyCode,
    required this.balanceMinor,
    required this.type,
  });

  final String currencyCode;

  /// Current balance; already includes future-dated transactions.
  final int balanceMinor;
  final AccountType type;
}

class AccountProjection {
  const AccountProjection({required this.daily, this.firstNegativeOn});

  /// One closing balance per day, `[today, today + days - 1]`.
  final List<({String date, int balanceMinor})> daily;
  final String? firstNegativeOn;
}

abstract final class ProjectionCalculator {
  static const _noAlert = {
    AccountType.creditCard,
    AccountType.loanPayable,
    AccountType.loanReceivable,
  };

  /// Projects each account over [days] days. Signs mirror the balance query:
  /// income +, expense -, transfer - at source and + `toAmountMinor` (or
  /// `amountMinor`) at destination, adjustment +. [extra] are other scheduled
  /// movements (loan installments) applied on their date, overdue ones today.
  static Map<String, AccountProjection> project({
    required Map<String, ProjectionAccount> accounts,
    required List<RecurringRule> rules,
    required List<PendingOccurrence> pending,
    required List<TransactionEntry> futureDated,
    required String today,
    int days = 90,
    List<ScheduledMovement> extra = const [],
  }) {
    final startDate = LocalDates.parse(today);
    final dates = [
      for (var i = 0; i < days; i++)
        LocalDates.format(DateTime(startDate.year, startDate.month, startDate.day + i)),
    ];
    final last = dates.last;
    final start = {for (final e in accounts.entries) e.key: e.value.balanceMinor};
    // date -> account -> delta
    final deltas = <String, Map<String, int>>{};

    void apply(String date, String? accountId, int delta) {
      if (accountId == null || !accounts.containsKey(accountId)) return;
      final day = date.compareTo(today) < 0 ? today : date;
      if (day.compareTo(last) > 0) return;
      final m = deltas.putIfAbsent(day, () => {});
      m.update(accountId, (v) => v + delta, ifAbsent: () => delta);
    }

    void move(
      String date,
      TransactionKind kind,
      String accountId,
      int amount,
      String? toAccountId,
      int? toAmount,
    ) {
      switch (kind) {
        case TransactionKind.income:
        case TransactionKind.adjustment:
          apply(date, accountId, amount);
        case TransactionKind.expense:
          apply(date, accountId, -amount);
        case TransactionKind.transfer:
          apply(date, accountId, -amount);
          apply(date, toAccountId, toAmount ?? amount);
      }
    }

    // Future-dated rows are inside the balance already: back them out of the
    // start and re-apply on their own date.
    for (final t in futureDated) {
      final date = LocalDates.format(t.occurredAt.toLocal());
      final to = t.toAccountId == null ? null : t.toAmountMinor ?? t.amountMinor;
      switch (t.kind) {
        case TransactionKind.income:
        case TransactionKind.adjustment:
          _add(start, t.accountId, -t.amountMinor);
        case TransactionKind.expense:
          _add(start, t.accountId, t.amountMinor);
        case TransactionKind.transfer:
          _add(start, t.accountId, t.amountMinor);
          if (to != null) _add(start, t.toAccountId, -to);
      }
      move(date, t.kind, t.accountId, t.amountMinor, t.toAccountId, t.toAmountMinor);
    }

    final byId = {for (final r in rules) r.id: r};
    // Open items stay at or after the rule head until they resolve, so the
    // schedule walk below must skip them.
    final parked = {for (final p in pending) (p.ruleId, p.dueOn)};
    for (final p in pending) {
      final r = byId[p.ruleId];
      if (r == null) continue;
      move(today, r.kind, r.accountId, r.amountMinor, r.toAccountId, r.toAmountMinor);
    }

    for (final r in rules) {
      final due = r.nextDueOn;
      if (r.status != RecurringStatus.active || due == null) continue;
      // Overdue, not yet generated occurrences land on today (see `apply`).
      final from = due.compareTo(today) < 0 ? due : today;
      for (final date in Schedule.between(r.schedule, from: from, to: last, startingAt: due)) {
        if (parked.contains((r.id, date))) continue;
        move(date, r.kind, r.accountId, r.amountMinor, r.toAccountId, r.toAmountMinor);
      }
    }

    for (final m in extra) {
      move(m.date, m.kind, m.accountId, m.amountMinor, m.toAccountId, m.toAmountMinor);
    }

    final result = <String, AccountProjection>{};
    for (final entry in accounts.entries) {
      var balance = start[entry.key]!;
      String? firstNegative;
      final daily = <({String date, int balanceMinor})>[];
      for (final date in dates) {
        balance += deltas[date]?[entry.key] ?? 0;
        daily.add((date: date, balanceMinor: balance));
        if (firstNegative == null && balance < 0 && !_noAlert.contains(entry.value.type)) {
          firstNegative = date;
        }
      }
      result[entry.key] = AccountProjection(daily: daily, firstNegativeOn: firstNegative);
    }
    return result;
  }

  static void _add(Map<String, int> m, String? id, int delta) {
    if (id == null || !m.containsKey(id)) return;
    m[id] = m[id]! + delta;
  }
}
