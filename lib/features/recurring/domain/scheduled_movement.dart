import '../../transactions/domain/transaction_entry.dart';

/// One movement expected on [date] (local `YYYY-MM-DD`), whatever produced
/// it. Recurring rules and loan installments both feed the projection and
/// the charts through this shape. Amounts are minor units of the currency
/// of [accountId]; for transfers [toAmountMinor] is in the destination
/// account currency.
class ScheduledMovement {
  const ScheduledMovement({
    required this.date,
    required this.kind,
    required this.accountId,
    required this.amountMinor,
    required this.currencyCode,
    required this.label,
    this.toAccountId,
    this.toAmountMinor,
    this.categoryId,
    this.loanId,
    this.countsAsOutflow = false,
  });

  final String date;
  final TransactionKind kind;
  final String accountId;
  final int amountMinor;
  final String currencyCode;
  final String? toAccountId;
  final int? toAmountMinor;
  final String? categoryId;
  final String label;
  final String? loanId;

  /// A transfer that still is money leaving the user (the principal of a
  /// payable loan installment). The heat map counts it; category bars never
  /// count transfers.
  final bool countsAsOutflow;
}
