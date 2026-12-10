import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../transactions/domain/transaction_validator.dart';
import 'loan.dart';

abstract final class LoanValidator {
  static const int maxRateBp = 100000;
  static const int maxTerm = 600;
  static const int maxIntervalDays = 366;

  static Map<String, String> validate(
    LoanDraft d, {
    required Map<String, AccountFacts> accounts,
  }) {
    final errors = <String, String>{};

    final name = d.name.trim();
    if (name.isEmpty || name.length > 80) {
      errors['name'] = 'El nombre debe tener entre 1 y 80 caracteres';
    }

    if (!Currency.isSupported(d.currencyCode)) {
      errors['currency'] = 'Moneda no admitida';
    }

    if (d.principalMinor <= 0) {
      errors['principal'] = 'El capital debe ser mayor que cero';
    } else if (d.principalMinor > kMaxAbsMinor) {
      errors['principal'] = 'Capital fuera de rango';
    }

    if (d.interestRateBp < 0 || d.interestRateBp > maxRateBp) {
      errors['rate'] = 'La tasa debe estar entre 0 y 1000 %';
    }

    final term = d.termCount;
    if (term == null) {
      if (d.interestMethod != InterestMethod.none) {
        errors['method'] = 'Un préstamo con interés necesita un plazo';
      }
    } else if (term < 1 || term > maxTerm) {
      errors['term'] = 'El plazo debe estar entre 1 y $maxTerm cuotas';
    }

    final days = d.intervalDays;
    if (d.frequency == LoanFrequency.custom) {
      if (days == null || days < 1 || days > maxIntervalDays) {
        errors['intervalDays'] = 'Indica entre 1 y $maxIntervalDays días';
      }
    } else if (days != null) {
      errors['intervalDays'] = 'Los días solo aplican a la frecuencia personalizada';
    }

    final first = d.firstDueOn;
    if (first != null && first.compareTo(d.startOn) < 0) {
      errors['firstDueOn'] = 'La primera cuota no puede ser anterior al inicio';
    }

    // A running loan needs a schedule to count installments against, and its
    // disbursement happened before the app: no disbursement transfer.
    if (d.alreadyPaidCount < 0 ||
        (term != null && d.alreadyPaidCount >= term) ||
        (d.alreadyPaidCount > 0 && (term == null || d.recordDisbursement))) {
      errors['alreadyPaid'] = 'Cuotas ya pagadas no válidas';
    }

    final accountId = d.paymentAccountId;
    final account = accountId == null ? null : accounts[accountId];
    if (accountId != null) {
      if (account == null) {
        errors['paymentAccount'] = 'La cuenta de pago no existe';
      } else if (account.isArchived) {
        errors['paymentAccount'] = 'La cuenta de pago está archivada';
      }
    }

    if (d.recordDisbursement) {
      if (accountId == null) {
        errors['paymentAccount'] = 'Selecciona la cuenta del desembolso';
      } else if (account != null && account.currencyCode != d.currencyCode) {
        final amount = d.disbursementAccountAmountMinor;
        if (amount == null || amount <= 0 || amount > kMaxAbsMinor) {
          errors['disbursementAmount'] = 'Indica el monto en la moneda de la cuenta';
        }
      }
    }
    return errors;
  }
}
