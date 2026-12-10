import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import 'account.dart';

abstract final class AccountValidator {
  static Map<String, String> validate(Account a) {
    final errors = <String, String>{};
    final name = a.name.trim();
    if (name.isEmpty) errors['name'] = 'Escribe un nombre';
    if (name.length > 80) errors['name'] = 'Máximo 80 caracteres';
    if (!Currency.isSupported(a.currencyCode)) {
      errors['currency'] = 'Moneda no soportada';
    }
    if (a.openingBalanceMinor.abs() > kMaxAbsMinor) {
      errors['openingBalance'] = 'Monto fuera de rango';
    }
    if (a.isCreditCard) {
      final limit = a.creditLimitMinor;
      if (limit != null && (limit < 0 || limit > kMaxAbsMinor)) {
        errors['creditLimit'] = 'Límite no válido';
      }
      for (final (field, day) in [
        ('statementDay', a.statementDay),
        ('paymentDueDay', a.paymentDueDay),
      ]) {
        if (day != null && (day < 1 || day > 31)) {
          errors[field] = 'Día entre 1 y 31';
        }
      }
    } else if (a.creditLimitMinor != null || a.statementDay != null || a.paymentDueDay != null) {
      errors['type'] = 'Solo las tarjetas tienen límite y fechas de corte';
    }
    final last4 = a.last4;
    if (last4 != null && !RegExp(r'^\d{4}$').hasMatch(last4)) {
      errors['last4'] = 'Exactamente 4 dígitos';
    }
    if ((a.institution?.length ?? 0) > 80) {
      errors['institution'] = 'Máximo 80 caracteres';
    }
    return errors;
  }
}
