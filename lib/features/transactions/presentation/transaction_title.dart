import '../../../l10n/l10n.dart';
import '../domain/transaction_entry.dart';

/// The name of a movement, the same in every list, table and detail: its
/// description or, without one, the most telling thing it has.
extension TransactionTitle on AppLocalizations {
  String transactionTitle(TransactionEntry e, {String? sourceName, String? categoryName}) {
    if (e.description.isNotEmpty) return e.description;
    return switch (e.kind) {
      TransactionKind.transfer => transactionTransfer,
      TransactionKind.adjustment => transactionBalanceAdjustment,
      TransactionKind.income ||
      TransactionKind.expense => sourceName ?? categoryName ?? e.counterpartyName ?? e.kind.label,
    };
  }
}
