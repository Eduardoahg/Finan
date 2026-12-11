import '../../../core/money/money.dart';
import '../../transactions/domain/transaction_validator.dart';
import 'goal.dart';

abstract final class GoalValidator {
  static const int maxNotesLength = 1000;

  /// [loanAccountIds] lists the accounts of type loan (payable/receivable):
  /// [AccountFacts] carries no type, and a goal cannot live in one of them.
  static Map<String, String> validate(
    GoalDraft d, {
    required Map<String, AccountFacts> accounts,
    Set<String> loanAccountIds = const {},
  }) {
    final errors = <String, String>{};

    final name = d.name.trim();
    if (name.isEmpty || name.length > 80) {
      errors['name'] = 'El nombre debe tener entre 1 y 80 caracteres';
    }

    if (d.targetMinor <= 0) {
      errors['target'] = 'El objetivo debe ser mayor que cero';
    } else if (d.targetMinor > kMaxAbsMinor) {
      errors['target'] = 'Objetivo fuera de rango';
    }

    final account = accounts[d.accountId];
    if (account == null) {
      errors['account'] = 'La cuenta no existe';
    } else if (account.isArchived) {
      errors['account'] = 'La cuenta está archivada';
    } else if (loanAccountIds.contains(d.accountId)) {
      errors['account'] = 'Una cuenta de préstamo no puede guardar una meta';
    } else if (account.currencyCode != d.currencyCode) {
      errors['currency'] = 'La moneda debe ser la de la cuenta';
    }

    final deadline = d.deadline;
    if (deadline != null && deadline.compareTo(d.startOn) <= 0) {
      errors['deadline'] = 'La fecha límite debe ser posterior al inicio';
    }

    if ((d.notes?.length ?? 0) > maxNotesLength) {
      errors['notes'] = 'Las notas admiten hasta $maxNotesLength caracteres';
    }
    return errors;
  }
}
