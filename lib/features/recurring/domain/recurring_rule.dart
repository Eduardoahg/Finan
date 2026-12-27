import 'package:freezed_annotation/freezed_annotation.dart';

import '../../transactions/domain/transaction_entry.dart';

part 'recurring_rule.freezed.dart';

enum RecurrenceFrequency { daily, weekly, monthly, yearly }

enum RecurringMode { autoPost, ask }

enum RecurringStatus { active, paused, ended }

/// When a rule fires. Dates are local `YYYY-MM-DD` strings.
/// [byMonthDay]: 1..31 or -1 (last day); monthly/yearly only.
@freezed
abstract class RecurringSchedule with _$RecurringSchedule {
  const factory RecurringSchedule({
    required RecurrenceFrequency frequency,
    @Default(1) int interval,
    int? byMonthDay,
    required String startOn,
    String? endOn,
    int? maxOccurrences,
  }) = _RecurringSchedule;
}

/// A stored recurring rule. Amounts are integer minor units.
@freezed
abstract class RecurringRule with _$RecurringRule {
  const factory RecurringRule({
    required String id,
    required String name,
    required TransactionKind kind,
    required String accountId,
    String? toAccountId,
    required int amountMinor,
    required String currencyCode,
    int? toAmountMinor,
    String? categoryId,
    String? incomeSourceId,
    String? counterpartyId,
    String? counterpartyName,
    PaymentMethod? paymentMethod,
    @Default('') String description,
    String? note,
    required RecurringSchedule schedule,
    required int occurrenceCount,
    String? nextDueOn,
    required RecurringMode mode,
    required RecurringStatus status,

    /// Time of the due-date notice, in minutes since local midnight; null
    /// means the default time.
    int? noticeMinute,
  }) = _RecurringRule;
}

/// User input for creating/editing a rule. Currency comes from the account.
@freezed
abstract class RecurringRuleDraft with _$RecurringRuleDraft {
  const factory RecurringRuleDraft({
    String? id,
    required String name,
    required TransactionKind kind,
    required String accountId,
    String? toAccountId,
    required int amountMinor,
    int? toAmountMinor,
    String? categoryId,
    String? incomeSourceId,
    String? counterpartyId,
    String? counterpartyName,
    PaymentMethod? paymentMethod,
    @Default('') String description,
    String? note,
    required RecurringSchedule schedule,
    required RecurringMode mode,
    int? noticeMinute,
  }) = _RecurringRuleDraft;
}
