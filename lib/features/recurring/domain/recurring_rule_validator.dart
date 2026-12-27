import '../../../core/money/money.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_validator.dart';
import 'recurring_rule.dart';

abstract final class RecurringRuleValidator {
  static const int maxInterval = 999;

  /// 23:59, in minutes since midnight.
  static const int maxNoticeMinute = 1439;

  static Map<String, String> validate(
    RecurringRuleDraft d, {
    required Map<String, AccountFacts> accounts,
  }) {
    final errors = <String, String>{};

    final name = d.name.trim();
    if (name.isEmpty || name.length > 80) {
      errors['name'] = 'El nombre debe tener entre 1 y 80 caracteres';
    }

    if (d.kind == TransactionKind.adjustment) {
      errors['kind'] = 'Un ajuste de saldo no puede ser recurrente';
    }

    final account = accounts[d.accountId];
    if (account == null) {
      errors['account'] = 'Selecciona una cuenta';
    } else if (account.isArchived) {
      errors['account'] = 'La cuenta está archivada';
    }

    if (d.amountMinor <= 0) {
      errors['amount'] = 'El monto debe ser mayor que cero';
    } else if (d.amountMinor > kMaxAbsMinor) {
      errors['amount'] = 'Monto fuera de rango';
    }

    if (d.kind == TransactionKind.transfer) {
      final to = d.toAccountId == null ? null : accounts[d.toAccountId];
      if (to == null) {
        errors['toAccount'] = 'Selecciona la cuenta destino';
      } else if (d.toAccountId == d.accountId) {
        errors['toAccount'] = 'La cuenta destino debe ser distinta';
      } else if (to.isArchived) {
        errors['toAccount'] = 'La cuenta destino está archivada';
      }
      // A missing toAmount between currencies is allowed: the generator
      // sends that occurrence to "Por confirmar".
      final toAmount = d.toAmountMinor;
      if (toAmount != null && (toAmount <= 0 || toAmount > kMaxAbsMinor)) {
        errors['toAmount'] = 'Monto recibido no válido';
      }
      if (d.categoryId != null) {
        errors['category'] = 'Las transferencias no llevan categoría';
      }
    } else if (d.toAccountId != null || d.toAmountMinor != null) {
      errors['toAccount'] = 'Solo las transferencias tienen cuenta destino';
    }

    final s = d.schedule;
    if (s.interval < 1 || s.interval > maxInterval) {
      errors['interval'] = 'El intervalo debe estar entre 1 y $maxInterval';
    }

    final day = s.byMonthDay;
    if (day != null) {
      if (s.frequency != RecurrenceFrequency.monthly && s.frequency != RecurrenceFrequency.yearly) {
        errors['byMonthDay'] = 'El día del mes solo aplica a reglas mensuales o anuales';
      } else if (day != -1 && (day < 1 || day > 31)) {
        errors['byMonthDay'] = 'Día del mes no válido';
      }
    }

    final endOn = s.endOn;
    if (endOn != null && endOn.compareTo(s.startOn) < 0) {
      errors['endOn'] = 'La fecha final no puede ser anterior al inicio';
    }

    final max = s.maxOccurrences;
    if (max != null && max < 1) {
      errors['maxOccurrences'] = 'Debe ser al menos 1';
    }
    final minute = d.noticeMinute;
    if (minute != null && (minute < 0 || minute > maxNoticeMinute)) {
      errors['noticeTime'] = 'Hora no válida';
    }

    return errors;
  }
}
