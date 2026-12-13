import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../transactions/domain/transaction_validator.dart';
import 'card_plan_kind.dart';
import 'loan.dart';

abstract final class LoanValidator {
  static const int maxRateBp = 1000000;
  static const int maxInsuranceLabel = 60;
  static const int maxTerm = 600;
  static const int maxIntervalDays = 366;
  static const int maxPercentBp = 10000;
  static const int maxGraceDays = 60;
  static const int maxCollateralNote = 200;

  static Map<String, String> validate(
    LoanDraft d, {
    required Map<String, AccountFacts> accounts,
    Set<String> creditCardIds = const {},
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
      errors['rate'] = 'La tasa debe estar entre 0 y 10000 %';
    }

    final term = d.termCount;
    if (d.interestMethod == InterestMethod.interestOnly) {
      if (term != null) {
        errors['term'] = 'Un préstamo de solo interés no lleva plazo';
      }
      if (d.interestRateBp <= 0) {
        errors['rate'] = 'Un préstamo de solo interés necesita una tasa mayor que cero';
      }
    }
    if (term == null) {
      if (d.interestMethod != InterestMethod.none &&
          d.interestMethod != InterestMethod.interestOnly) {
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
      } else if (account.isArchived && !_editsCardPlan(d)) {
        errors['paymentAccount'] = 'La cuenta de pago está archivada';
      }
    }

    final disbursementId = d.disbursementAccountId;
    if (disbursementId != null) {
      final target = accounts[disbursementId];
      if (target == null) {
        errors['disbursementAccount'] = 'La cuenta del desembolso no existe';
      } else if (target.isArchived) {
        errors['disbursementAccount'] = 'La cuenta del desembolso está archivada';
      }
    }

    if (d.recordDisbursement) {
      // The disbursement goes to its own account, else to the payment one.
      final targetId = disbursementId ?? accountId;
      final target = targetId == null ? null : accounts[targetId];
      if (targetId == null) {
        errors['paymentAccount'] = 'Selecciona la cuenta del desembolso';
      } else if (target != null && target.currencyCode != d.currencyCode) {
        final amount = d.disbursementAccountAmountMinor;
        if (amount == null || amount <= 0 || amount > kMaxAbsMinor) {
          errors['disbursementAmount'] = 'Indica el monto en la moneda de la cuenta';
        }
      }
    }

    _validateTerms(d, errors, hasPaymentAccount: accountId != null);
    _validateCardPlan(d, errors, accounts: accounts, creditCardIds: creditCardIds);
    return errors;
  }

  /// An edit of a card plan paid with its own (possibly archived) card.
  static bool _editsCardPlan(LoanDraft d) =>
      d.id != null && d.cardPlanKind != null && d.paymentAccountId == d.cardAccountId;

  /// Card plans: a payable loan collected by a credit card, without late
  /// fees, penalties, insurances, collateral or guarantees.
  static void _validateCardPlan(
    LoanDraft d,
    Map<String, String> errors, {
    required Map<String, AccountFacts> accounts,
    required Set<String> creditCardIds,
  }) {
    final kind = d.cardPlanKind;
    final cardId = d.cardAccountId;
    if (kind == null) {
      if (cardId != null) errors['card'] = 'Indica el tipo de plan de tarjeta';
      if (d.purchaseCategoryId != null) {
        errors['purchaseCategory'] = 'La categoría solo aplica a una compra en cuotas';
      }
      return;
    }

    final card = cardId == null ? null : accounts[cardId];
    if (cardId == null || card == null || !creditCardIds.contains(cardId)) {
      errors['card'] = 'Selecciona una tarjeta de crédito';
    } else if (card.isArchived && d.id == null) {
      // Only new plans: an archived card's plans can still be edited.
      errors['card'] = 'La tarjeta está archivada';
    } else if (card.currencyCode != d.currencyCode) {
      errors['currency'] = 'El plan debe usar la moneda de la tarjeta';
    }
    if (cardId != null && d.paymentAccountId != cardId) {
      errors['paymentAccount'] = 'Las cuotas de un plan se pagan con la tarjeta';
    }

    if (d.direction != LoanDirection.payable) {
      errors['direction'] = 'Un plan de tarjeta es siempre algo que debes';
    }
    final methodOk = switch (d.interestMethod) {
      InterestMethod.none => d.interestRateBp == 0,
      InterestMethod.french => d.interestRateBp > 0,
      _ => false,
    };
    if (!methodOk) {
      errors['method'] = 'Un plan sin interés lleva tasa 0; con interés, cuota fija y tasa';
    }
    if (d.termCount == null) {
      errors['term'] = 'Indica el número de cuotas';
    }
    if (d.lateFeeKind != LateFeeKind.none || d.lateGraceDays != 0) {
      errors['lateFee'] = 'Un plan de tarjeta no lleva mora';
    }
    if (d.prepayPenaltyBp != 0 || d.prepayPenaltyMonths != null) {
      errors['prepayPenalty'] = 'Un plan de tarjeta no lleva penalidad';
    }
    if (d.insurances.isNotEmpty) {
      errors['insurances'] = 'Un plan de tarjeta no lleva seguros';
    }
    if (d.guarantees.isNotEmpty) {
      errors['guarantees'] = 'Un plan de tarjeta no lleva garantías';
    }
    if (d.collateralKind != CollateralKind.none || d.collateralNote != null) {
      errors['collateral'] = 'Un plan de tarjeta no lleva garantía';
    }
    if (d.closingCostMinor != 0) {
      errors['closingCost'] = 'Un plan de tarjeta no lleva gastos de cierre';
    }

    switch (kind) {
      case CardPlanKind.extraFinancing:
        // Money already received before the app (a running plan) records no
        // disbursement and needs no destination.
        final target = d.disbursementAccountId;
        if (target == cardId || (d.recordDisbursement && target == null)) {
          errors['disbursementAccount'] = 'Selecciona la cuenta que recibe el dinero';
        }
        if (d.purchaseCategoryId != null) {
          errors['purchaseCategory'] = 'La categoría solo aplica a una compra en cuotas';
        }
      case CardPlanKind.installmentPurchase:
        if (d.purchaseCategoryId == null) {
          errors['purchaseCategory'] = 'Selecciona la categoría de la compra';
        }
        if (d.disbursementAccountId != null || d.recordDisbursement) {
          errors['disbursementAccount'] = 'Una compra en cuotas no tiene desembolso';
        }
    }
  }

  static void _validateTerms(
    LoanDraft d,
    Map<String, String> errors, {
    required bool hasPaymentAccount,
  }) {
    final receivable = d.direction == LoanDirection.receivable;

    if (d.closingCostMinor < 0 || d.closingCostMinor >= d.principalMinor) {
      errors['closingCost'] = 'Los gastos de cierre deben ser menores que el capital';
    } else if (d.closingCostMinor > 0) {
      if (receivable) {
        errors['closingCost'] = 'Los gastos de cierre solo aplican a lo que debes';
      } else if (!hasPaymentAccount) {
        errors['closingCost'] = 'Selecciona la cuenta con la que pagas los gastos de cierre';
      }
    }

    switch (d.lateFeeKind) {
      case LateFeeKind.none:
        break;
      case LateFeeKind.percent:
        if (d.lateFeeBp < 1 || d.lateFeeBp > maxPercentBp) {
          errors['lateFee'] = 'El recargo debe estar entre 0,01 % y 100 %';
        }
      case LateFeeKind.fixed:
        if (d.lateFeeMinor < 1 || d.lateFeeMinor > kMaxAbsMinor) {
          errors['lateFee'] = 'El recargo debe ser mayor que cero';
        }
    }

    if (d.lateGraceDays < 0 || d.lateGraceDays > maxGraceDays) {
      errors['lateGrace'] = 'Los días de gracia deben estar entre 0 y $maxGraceDays';
    }

    if (d.prepayPenaltyBp < 0 || d.prepayPenaltyBp > maxPercentBp) {
      errors['prepayPenalty'] = 'La penalidad debe estar entre 0 y 100 %';
    }
    final months = d.prepayPenaltyMonths;
    if (months != null && (months < 1 || months > maxTerm)) {
      errors['prepayMonths'] = 'Los meses de penalidad deben estar entre 1 y $maxTerm';
    }

    final note = d.collateralNote;
    if (note != null && note.length > maxCollateralNote) {
      errors['collateralNote'] = 'La nota de garantía admite hasta $maxCollateralNote caracteres';
    }

    if (d.insurances.isNotEmpty) {
      if (receivable) {
        errors['insurances'] = 'Los seguros solo aplican a lo que debes';
      } else if (d.insurances.any((i) => i.amountMinor <= 0 || i.amountMinor > kMaxAbsMinor)) {
        errors['insurances'] = 'El monto del seguro debe ser mayor que cero';
      } else if (d.insurances.any(
        (i) => i.endsOn != null && i.endsOn!.compareTo(i.effectiveOn) <= 0,
      )) {
        errors['insurances'] = 'El fin del seguro debe ser posterior a su inicio';
      } else if (d.insurances.any((i) => (i.label?.length ?? 0) > maxInsuranceLabel)) {
        errors['insurances'] = 'El nombre del seguro admite hasta $maxInsuranceLabel caracteres';
      }
    }

    if (d.guarantees.isNotEmpty &&
        (receivable ||
            d.guarantees.any((g) => g.amountMinor <= 0 || g.amountMinor > kMaxAbsMinor))) {
      errors['guarantees'] = receivable
          ? 'Las garantías solo aplican a lo que debes'
          : 'El monto de la garantía debe ser mayor que cero';
    }
  }
}
