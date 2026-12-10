import '../../../core/money/money.dart';
import 'transaction_entry.dart';

/// Minimal account facts the validator needs (keeps it independent of the
/// accounts feature).
typedef AccountFacts = ({String currencyCode, bool isArchived});

abstract final class TransactionValidator {
  static const int maxTags = 10;

  static Map<String, String> validate(
    TransactionDraft d, {
    required Map<String, AccountFacts> accounts,
    required String baseCurrency,
  }) {
    final errors = <String, String>{};
    final account = accounts[d.accountId];
    if (account == null) {
      errors['account'] = 'Selecciona una cuenta';
    }

    if (d.kind == TransactionKind.adjustment) {
      if (d.amountMinor == 0) errors['amount'] = 'El ajuste no puede ser cero';
    } else if (d.amountMinor <= 0) {
      errors['amount'] = 'El monto debe ser mayor que cero';
    }
    if (d.amountMinor.abs() > kMaxAbsMinor) errors['amount'] = 'Monto fuera de rango';

    if (d.kind == TransactionKind.transfer) {
      final to = d.toAccountId == null ? null : accounts[d.toAccountId];
      if (to == null) {
        errors['toAccount'] = 'Selecciona la cuenta destino';
      } else if (d.toAccountId == d.accountId) {
        errors['toAccount'] = 'La cuenta destino debe ser distinta';
      } else if (account != null && to.currencyCode != account.currencyCode) {
        final toAmount = d.toAmountMinor;
        if (toAmount == null || toAmount <= 0) {
          errors['toAmount'] = 'Indica el monto recibido';
        } else if (toAmount > kMaxAbsMinor) {
          errors['toAmount'] = 'Monto fuera de rango';
        }
      }
    } else if (d.toAccountId != null || d.toAmountMinor != null) {
      errors['toAccount'] = 'Solo las transferencias tienen cuenta destino';
    }

    if (d.incomeSourceId != null && d.kind != TransactionKind.income) {
      errors['incomeSource'] = 'Solo los ingresos tienen fuente';
    }
    if (d.paymentMethod != null && d.kind != TransactionKind.expense) {
      errors['paymentMethod'] = 'Solo los gastos tienen método de pago';
    }
    if (d.categoryId != null &&
        (d.kind == TransactionKind.transfer || d.kind == TransactionKind.adjustment)) {
      errors['category'] = 'Las transferencias no llevan categoría';
    }

    if (account != null && account.currencyCode != baseCurrency) {
      final rate = d.fxRateE8;
      if (rate == null || rate <= 0) {
        errors['fxRate'] = 'Indica la tasa de cambio';
      }
    }

    if (d.description.length > 120) errors['description'] = 'Máximo 120 caracteres';
    if ((d.note?.length ?? 0) > 1000) errors['note'] = 'Máximo 1000 caracteres';
    if ((d.counterpartyName?.trim().length ?? 0) > 80) {
      errors['counterparty'] = 'Máximo 80 caracteres';
    }
    if (d.tags.length > maxTags) {
      errors['tags'] = 'Máximo $maxTags etiquetas';
    } else if (d.tags.any((t) => t.trim().isEmpty || t.trim().length > 40)) {
      errors['tags'] = 'Cada etiqueta debe tener entre 1 y 40 caracteres';
    }
    if (d.occurredAt.year < 1970 || d.occurredAt.year > 2100) {
      errors['date'] = 'Fecha no válida';
    }
    return errors;
  }

  /// Splits "viaje, trabajo ,  viaje" → ["viaje", "trabajo"].
  static List<String> parseTags(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in text.split(',')) {
      final tag = raw.trim();
      if (tag.isEmpty) continue;
      if (seen.add(tag.toLowerCase())) result.add(tag);
    }
    return result;
  }
}
