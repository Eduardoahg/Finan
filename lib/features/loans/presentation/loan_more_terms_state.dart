import 'package:flutter/widgets.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account.dart';
import '../domain/loan.dart';
import '../domain/loan_charges.dart';
import '../domain/loan_progress.dart';
import '../domain/loan_terms_extra.dart';

/// One insurance row of the form.
class InsuranceInput {
  InsuranceInput({
    this.kind = InsuranceKind.life,
    String label = '',
    String amount = '',
    required this.effectiveOn,
    this.endsOn,
  }) : label = TextEditingController(text: label),
       amount = TextEditingController(text: amount);

  InsuranceKind kind;
  final TextEditingController label;
  final TextEditingController amount;
  DateTime effectiveOn;

  /// Set for a policy that already ended; kept as is (read-only in the UI).
  final DateTime? endsOn;

  void dispose() {
    label.dispose();
    amount.dispose();
  }
}

/// One pledged savings account row of the form.
class GuaranteeInput {
  GuaranteeInput({this.accountId, String amount = ''})
    : amount = TextEditingController(text: amount);

  String? accountId;
  final TextEditingController amount;

  void dispose() => amount.dispose();
}

/// Inputs of the "Más condiciones" section: closing cost, late fee,
/// prepayment penalty, collateral and insurances. It owns the controllers
/// and turns them into the matching [LoanDraft] fields.
class LoanMoreTermsState {
  LoanMoreTermsState({
    Loan? loan,
    List<LoanInsurance> insurances = const [],
    List<LoanGuarantee> guarantees = const [],
    Map<String, Account> accounts = const {},
  }) {
    if (loan == null) return;
    final currency = Currency.of(loan.currencyCode);
    if (loan.closingCostMinor > 0) {
      closingAmount.text = _formatter.toEditableText(loan.closingCostMinor, currency);
    }
    lateKind = loan.lateFeeKind;
    switch (loan.lateFeeKind) {
      case LateFeeKind.none:
        break;
      case LateFeeKind.percent:
        lateValue.text = LoanProgress.rateText(loan.lateFeeBp);
      case LateFeeKind.fixed:
        lateValue.text = _formatter.toEditableText(loan.lateFeeMinor, currency);
    }
    if (loan.lateGraceDays > 0) lateGrace.text = '${loan.lateGraceDays}';
    if (loan.prepayPenaltyBp > 0) prepayPercent.text = LoanProgress.rateText(loan.prepayPenaltyBp);
    prepayMonths.text = loan.prepayPenaltyMonths?.toString() ?? '';
    collateralKind = loan.collateralKind;
    collateralNote.text = loan.collateralNote ?? '';
    for (final i in insurances) {
      this.insurances.add(
        InsuranceInput(
          kind: i.kind,
          label: i.label ?? '',
          amount: _formatter.toEditableText(i.amountMinor, currency),
          effectiveOn: LocalDates.parse(i.effectiveOn),
          endsOn: i.endsOn == null ? null : LocalDates.parse(i.endsOn!),
        ),
      );
    }
    for (final g in guarantees) {
      final account = accounts[g.accountId];
      this.guarantees.add(
        GuaranteeInput(
          accountId: g.accountId,
          amount: account == null ? '' : _formatter.toEditableText(g.amountMinor, account.currency),
        ),
      );
    }
  }

  static const _formatter = MoneyFormatter();

  final closingAmount = TextEditingController();
  final closingPercent = TextEditingController();
  final closingMin = TextEditingController();
  final closingMax = TextEditingController();
  LateFeeKind lateKind = LateFeeKind.none;
  final lateValue = TextEditingController();
  final lateGrace = TextEditingController();
  final prepayPercent = TextEditingController();
  final prepayMonths = TextEditingController();
  CollateralKind collateralKind = CollateralKind.none;
  final collateralNote = TextEditingController();
  final insurances = <InsuranceInput>[];
  final guarantees = <GuaranteeInput>[];

  /// Anything set: the section starts expanded when editing such a loan.
  bool get hasValues =>
      closingAmount.text.isNotEmpty ||
      lateKind != LateFeeKind.none ||
      lateGrace.text.isNotEmpty ||
      prepayPercent.text.isNotEmpty ||
      collateralKind != CollateralKind.none ||
      insurances.isNotEmpty;

  void dispose() {
    for (final c in [
      closingAmount,
      closingPercent,
      closingMin,
      closingMax,
      lateValue,
      lateGrace,
      prepayPercent,
      prepayMonths,
      collateralNote,
    ]) {
      c.dispose();
    }
    for (final i in insurances) {
      i.dispose();
    }
    for (final g in guarantees) {
      g.dispose();
    }
  }

  /// Fills the closing cost from the percentage helper (when one is typed).
  void recomputeClosing(int principalMinor, Currency currency) {
    final percent = DecimalParser.parseScaled(closingPercent.text, 2);
    if (!percent.isOk) return;
    final amount = LoanCharges.closingCost(
      principalMinor: principalMinor,
      percentBp: percent.value!,
      minMinor: _optionalMoney(closingMin.text, currency),
      maxMinor: _optionalMoney(closingMax.text, currency),
    );
    closingAmount.text = _formatter.toEditableText(amount, currency);
  }

  /// A hand-typed amount replaces the percentage helper.
  void clearClosingHelper() {
    closingPercent.clear();
    closingMin.clear();
    closingMax.clear();
  }

  static int? _optionalMoney(String text, Currency currency) {
    final parsed = MoneyParser.parse(text, currency);
    return parsed.isOk ? parsed.value : null;
  }

  /// Adds the fields of this section to [d]. With [l10n] (strict) malformed
  /// inputs are recorded in [errors]; without it they are skipped.
  /// [payable] false drops what only applies to "Debo" loans.
  LoanDraft applyTo(
    LoanDraft d,
    Map<String, String> errors, {
    AppLocalizations? l10n,
    required Currency currency,
    required bool payable,
    required Map<String, Account> accounts,
  }) {
    final strict = l10n != null;

    var closing = 0;
    if (payable && closingAmount.text.trim().isNotEmpty) {
      final parsed = MoneyParser.parse(closingAmount.text, currency);
      if (parsed.isOk) {
        closing = parsed.value!;
      } else if (strict) {
        errors['closingCost'] = parsed.message!;
      }
    }

    var feeBp = 0;
    var feeMinor = 0;
    if (lateKind == LateFeeKind.percent) {
      final parsed = DecimalParser.parseScaled(lateValue.text, 2);
      if (parsed.isOk) {
        feeBp = parsed.value!;
      } else if (strict) {
        errors['lateFee'] = parsed.message!;
      }
    } else if (lateKind == LateFeeKind.fixed) {
      final parsed = MoneyParser.parse(lateValue.text, currency);
      if (parsed.isOk) {
        feeMinor = parsed.value!;
      } else if (strict) {
        errors['lateFee'] = parsed.message!;
      }
    }

    final grace = lateGrace.text.trim().isEmpty ? 0 : int.tryParse(lateGrace.text.trim());
    if (grace == null && strict) errors['lateGrace'] = l10n.loanFormInvalidTerm;

    var penaltyBp = 0;
    if (prepayPercent.text.trim().isNotEmpty) {
      final parsed = DecimalParser.parseScaled(prepayPercent.text, 2);
      if (parsed.isOk) {
        penaltyBp = parsed.value!;
      } else if (strict) {
        errors['prepayPenalty'] = parsed.message!;
      }
    }
    final monthsText = prepayMonths.text.trim();
    final months = monthsText.isEmpty ? null : int.tryParse(monthsText);
    if (monthsText.isNotEmpty && months == null && strict) {
      errors['prepayMonths'] = l10n.loanFormInvalidTerm;
    }

    final kind = !payable && collateralKind == CollateralKind.savings
        ? CollateralKind.none
        : collateralKind;
    final note = collateralNote.text.trim();

    final insuranceDrafts = <LoanInsuranceDraft>[];
    if (payable) {
      for (final row in insurances) {
        final parsed = MoneyParser.parse(row.amount.text, currency);
        if (!parsed.isOk) {
          if (strict) errors['insurances'] = parsed.message!;
          continue;
        }
        final label = row.label.text.trim();
        insuranceDrafts.add(
          LoanInsuranceDraft(
            kind: row.kind,
            label: label.isEmpty ? null : label,
            amountMinor: parsed.value!,
            effectiveOn: LocalDates.format(row.effectiveOn),
            endsOn: row.endsOn == null ? null : LocalDates.format(row.endsOn!),
          ),
        );
      }
    }

    final guaranteeDrafts = <LoanGuaranteeDraft>[];
    if (kind == CollateralKind.savings) {
      for (final row in guarantees) {
        final account = row.accountId == null ? null : accounts[row.accountId];
        if (account == null) {
          if (strict) errors['guarantees'] = l10n.loanGuaranteePickAccount;
          continue;
        }
        final parsed = MoneyParser.parse(row.amount.text, account.currency);
        if (!parsed.isOk) {
          if (strict) errors['guarantees'] = parsed.message!;
          continue;
        }
        guaranteeDrafts.add(LoanGuaranteeDraft(accountId: account.id, amountMinor: parsed.value!));
      }
    }

    return d.copyWith(
      closingCostMinor: closing,
      lateFeeKind: lateKind,
      lateFeeBp: feeBp,
      lateFeeMinor: feeMinor,
      lateGraceDays: grace ?? 0,
      prepayPenaltyBp: penaltyBp,
      prepayPenaltyMonths: months,
      collateralKind: kind,
      collateralNote: note.isEmpty ? null : note,
      insurances: insuranceDrafts,
      guarantees: guaranteeDrafts,
    );
  }
}
