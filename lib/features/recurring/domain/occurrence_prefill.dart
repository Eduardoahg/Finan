import '../../transactions/domain/transaction_entry.dart';
import 'recurring_rule.dart';

/// Builds the draft a rule would post for [dueOn], to prefill the
/// transaction form when the user edits a pending occurrence.
TransactionDraft occurrencePrefill(RecurringRule rule, String dueOn, DateTime time) {
  final parts = dueOn.split('-');
  return TransactionDraft(
    kind: rule.kind,
    accountId: rule.accountId,
    amountMinor: rule.amountMinor,
    occurredAt: DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
      time.hour,
      time.minute,
    ),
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
