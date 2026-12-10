import '../../../core/utils/dates.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'recurring_rule.dart';

/// Builds the draft a rule would post for [dueOn], to prefill the
/// transaction form when the user edits a pending occurrence. Null when
/// [dueOn] is not a real `YYYY-MM-DD` date (it comes from the route).
TransactionDraft? occurrencePrefill(RecurringRule rule, String dueOn, DateTime time) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(dueOn);
  if (match == null) return null;
  final day = DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
    time.hour,
    time.minute,
  );
  if (LocalDates.format(day) != dueOn) return null;
  return TransactionDraft(
    kind: rule.kind,
    accountId: rule.accountId,
    amountMinor: rule.amountMinor,
    occurredAt: day,
    toAccountId: rule.toAccountId,
    toAmountMinor: rule.toAmountMinor,
    categoryId: rule.categoryId,
    incomeSourceId: rule.incomeSourceId,
    counterpartyName: rule.counterpartyName,
    paymentMethod: rule.paymentMethod,
    description: rule.description,
    note: rule.note,
    origin: TransactionOrigin.recurring,
    recurringRuleId: rule.id,
    recurringDueOn: dueOn,
  );
}
