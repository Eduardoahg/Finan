import 'package:freezed_annotation/freezed_annotation.dart';

import 'card_plan_kind.dart';
import 'loan_terms_extra.dart';

part 'loan.freezed.dart';

/// [payable] = the user owes; [receivable] = the user lent.
enum LoanDirection { payable, receivable }

/// [interestOnly] = interest-only loan, capital due at the end (no term).
enum InterestMethod { none, flat, french, interestOnly }

/// How the rate was typed; the stored rate is always annual.
enum RateEntry { annual, perPeriod }

enum LateFeeKind { none, percent, fixed }

enum CollateralKind { none, property, vehicle, savings, other }

enum InsuranceKind { life, fire, vehicle, other }

enum LoanFrequency { weekly, biweekly, monthly, custom }

enum LoanStatus { active, paid, writtenOff }

enum InstallmentStatus { due, partial, paid, skipped }

enum LoanPaymentKind {
  installment,
  extra,
  disbursement,
  writeOff,
  closingCost;

  /// Whether it pays the loan down after it was created: only these lock the
  /// terms and can be undone. The disbursement and the closing cost are part
  /// of creating the loan.
  bool get isRepayment => this == installment || this == extra || this == writeOff;
}

enum ExtraPaymentMode { reduceTerm, lowerInstallment }

/// A stored loan. Amounts are integer minor units in [currencyCode].
/// Dates are local `YYYY-MM-DD` strings.
@freezed
abstract class Loan with _$Loan {
  const Loan._();

  const factory Loan({
    required String id,
    required String name,
    required LoanDirection direction,
    String? counterpartyId,
    String? counterpartyName,
    required String accountId,
    String? paymentAccountId,
    required int principalMinor,
    required String currencyCode,
    required int interestRateBp,
    required InterestMethod interestMethod,
    required String startOn,
    int? termCount,
    required LoanFrequency frequency,
    int? intervalDays,
    String? firstDueOn,
    required LoanStatus status,
    String? notes,
    required int remainingPrincipalMinor,

    /// A disbursement transfer is stored for this loan.
    @Default(false) bool hasDisbursement,

    /// Disbursement amount on the payment-account side (its currency).
    int? disbursementAccountAmountMinor,

    @Default(RateEntry.annual) RateEntry rateEntry,
    @Default(0) int closingCostMinor,
    @Default(LateFeeKind.none) LateFeeKind lateFeeKind,
    @Default(0) int lateFeeBp,
    @Default(0) int lateFeeMinor,
    @Default(0) int lateGraceDays,
    @Default(0) int prepayPenaltyBp,
    int? prepayPenaltyMonths,
    @Default(CollateralKind.none) CollateralKind collateralKind,
    String? collateralNote,

    /// Credit card that collects a card plan (null for other loans).
    String? cardAccountId,
    CardPlanKind? cardPlanKind,

    /// Where the disbursement went; null = [paymentAccountId].
    String? disbursementAccountId,

    /// Category of the purchase expense of an installment purchase.
    String? purchaseCategoryId,
  }) = _Loan;

  /// A credit-card plan: no installment notices, overdue state or late fees.
  bool get isCardPlan => cardPlanKind != null;
}

/// One scheduled installment. [paidMinor] is the amount already applied.
@freezed
abstract class LoanInstallment with _$LoanInstallment {
  const LoanInstallment._();

  const factory LoanInstallment({
    required String id,
    required String loanId,
    required int seq,
    required String dueOn,
    required int principalMinor,
    required int interestMinor,
    @Default(0) int feeMinor,
    @Default(0) int insuranceMinor,
    @Default(0) int paidMinor,
    required InstallmentStatus status,

    /// Card plan row the user undid: it is not posted by itself again (and
    /// holds back the later ones) until it is paid by hand.
    @Default(false) bool autoPostSkipped,
  }) = _LoanInstallment;

  int get totalMinor => principalMinor + interestMinor + insuranceMinor + feeMinor;
}

@freezed
abstract class LoanPayment with _$LoanPayment {
  const factory LoanPayment({
    required String id,
    required String loanId,
    String? installmentId,
    required String paidOn,
    String? principalTxId,
    String? interestTxId,
    String? feeTxId,
    String? insuranceTxId,
    required LoanPaymentKind kind,

    /// Amounts applied by this payment, in the loan currency.
    @Default(0) int principalMinor,
    @Default(0) int interestMinor,
    @Default(0) int feeMinor,
    @Default(0) int insuranceMinor,
  }) = _LoanPayment;
}

/// User input for creating/editing a loan.
@freezed
abstract class LoanDraft with _$LoanDraft {
  const factory LoanDraft({
    String? id,
    required String name,
    required LoanDirection direction,
    String? counterpartyName,
    required String currencyCode,
    required int principalMinor,
    required int interestRateBp,
    required InterestMethod interestMethod,
    int? termCount,
    required LoanFrequency frequency,
    int? intervalDays,
    required String startOn,
    String? firstDueOn,
    String? paymentAccountId,
    String? notes,
    @Default(false) bool recordDisbursement,
    int? disbursementAccountAmountMinor,
    @Default(0) int alreadyPaidCount,

    @Default(RateEntry.annual) RateEntry rateEntry,
    @Default(0) int closingCostMinor,
    @Default(LateFeeKind.none) LateFeeKind lateFeeKind,
    @Default(0) int lateFeeBp,
    @Default(0) int lateFeeMinor,
    @Default(0) int lateGraceDays,
    @Default(0) int prepayPenaltyBp,
    int? prepayPenaltyMonths,
    @Default(CollateralKind.none) CollateralKind collateralKind,
    String? collateralNote,
    @Default(<LoanInsuranceDraft>[]) List<LoanInsuranceDraft> insurances,
    @Default(<LoanGuaranteeDraft>[]) List<LoanGuaranteeDraft> guarantees,

    /// Card plan: the `creditCard` account that collects the installments
    /// (must equal [paymentAccountId]) and the plan kind; both or neither.
    String? cardAccountId,
    CardPlanKind? cardPlanKind,

    /// Account that receives the disbursement; null = [paymentAccountId].
    /// Required (and not the card) for a [CardPlanKind.extraFinancing] that
    /// records its disbursement.
    String? disbursementAccountId,

    /// Expense category of the purchase; only (and required) for
    /// [CardPlanKind.installmentPurchase].
    String? purchaseCategoryId,
  }) = _LoanDraft;
}
