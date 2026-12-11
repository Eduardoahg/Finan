import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction_entry.freezed.dart';

enum TransactionKind {
  income('Ingreso'),
  expense('Gasto'),
  transfer('Transferencia'),
  adjustment('Ajuste de saldo');

  const TransactionKind(this.label);
  final String label;

  /// Transfers and adjustments never count as income or expense.
  bool get countsInReports => this == income || this == expense;
}

enum TransactionStatus { cleared, pending }

enum TransactionOrigin { manual, recurring, importCsv, importJson, paste, email, ai }

enum PaymentMethod {
  cash('Efectivo'),
  debitCard('Tarjeta de débito'),
  creditCard('Tarjeta de crédito'),
  bankTransfer('Transferencia bancaria'),
  check('Cheque'),
  mobile('Pago móvil'),
  other('Otro');

  const PaymentMethod(this.label);
  final String label;
}

/// A stored movement of money. Amounts are integer minor units.
@freezed
abstract class TransactionEntry with _$TransactionEntry {
  const factory TransactionEntry({
    required String id,
    required TransactionKind kind,
    required TransactionStatus status,
    required DateTime occurredAt,
    required String accountId,
    required int amountMinor,
    required String currencyCode,
    required int fxRateE8,
    required int baseAmountMinor,
    required TransactionOrigin origin,
    String? toAccountId,
    int? toAmountMinor,
    String? toCurrencyCode,
    String? categoryId,
    String? incomeSourceId,
    String? counterpartyId,
    String? counterpartyName,
    PaymentMethod? paymentMethod,
    @Default('') String description,
    String? note,
    @Default(<String>[]) List<String> tags,
    String? externalRef,
    String? recurringRuleId,

    /// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
    String? recurringDueOn,
    String? loanId,

    /// Goal of the live contribution backed by this transfer, if any. Such a
    /// transfer is edited from the goal, not from the transactions list.
    String? goalId,
  }) = _TransactionEntry;
}

/// User input for creating or editing a transaction.
@freezed
abstract class TransactionDraft with _$TransactionDraft {
  const factory TransactionDraft({
    /// Null when creating.
    String? id,
    required TransactionKind kind,
    required String accountId,
    required int amountMinor,
    required DateTime occurredAt,
    @Default(TransactionStatus.cleared) TransactionStatus status,
    String? toAccountId,

    /// Required for transfers between different currencies.
    int? toAmountMinor,

    /// Rate account currency → base currency (× 10^8). Required when the
    /// account currency differs from the base currency.
    int? fxRateE8,
    String? categoryId,
    String? incomeSourceId,
    String? counterpartyName,
    PaymentMethod? paymentMethod,
    @Default('') String description,
    String? note,
    @Default(<String>[]) List<String> tags,
    @Default(TransactionOrigin.manual) TransactionOrigin origin,

    /// Stable key of the imported line, used to skip duplicates.
    String? externalRef,
    String? recurringRuleId,

    /// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
    String? recurringDueOn,
    String? loanId,
  }) = _TransactionDraft;

  factory TransactionDraft.fromEntry(TransactionEntry e) => TransactionDraft(
    id: e.id,
    kind: e.kind,
    accountId: e.accountId,
    amountMinor: e.amountMinor,
    occurredAt: e.occurredAt,
    status: e.status,
    toAccountId: e.toAccountId,
    toAmountMinor: e.toAmountMinor,
    fxRateE8: e.fxRateE8,
    categoryId: e.categoryId,
    incomeSourceId: e.incomeSourceId,
    counterpartyName: e.counterpartyName,
    paymentMethod: e.paymentMethod,
    description: e.description,
    note: e.note,
    tags: e.tags,
    origin: e.origin,
    externalRef: e.externalRef,
    recurringRuleId: e.recurringRuleId,
    recurringDueOn: e.recurringDueOn,
    loanId: e.loanId,
  );
}
