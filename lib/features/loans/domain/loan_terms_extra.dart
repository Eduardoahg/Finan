import 'package:freezed_annotation/freezed_annotation.dart';

import 'loan.dart';

part 'loan_terms_extra.freezed.dart';

/// Annual rate in force from [effectiveOn] (local `YYYY-MM-DD`).
@freezed
abstract class LoanRateChange with _$LoanRateChange {
  const factory LoanRateChange({
    required String id,
    required String loanId,
    required String effectiveOn,
    required int rateBp,
  }) = _LoanRateChange;
}

/// Insurance charged with each installment from [effectiveOn] to [endsOn].
@freezed
abstract class LoanInsurance with _$LoanInsurance {
  const factory LoanInsurance({
    required String id,
    required String loanId,
    required InsuranceKind kind,
    String? label,
    required int amountMinor,
    required String effectiveOn,
    String? endsOn,
  }) = _LoanInsurance;
}

@freezed
abstract class LoanInsuranceDraft with _$LoanInsuranceDraft {
  const factory LoanInsuranceDraft({
    required InsuranceKind kind,
    String? label,
    required int amountMinor,
    required String effectiveOn,

    /// Exclusive end date of a policy that already ended (null: open).
    String? endsOn,
  }) = _LoanInsuranceDraft;
}

/// Savings account pledged as collateral for [amountMinor].
@freezed
abstract class LoanGuarantee with _$LoanGuarantee {
  const factory LoanGuarantee({
    required String id,
    required String loanId,
    required String accountId,
    required int amountMinor,
  }) = _LoanGuarantee;
}

@freezed
abstract class LoanGuaranteeDraft with _$LoanGuaranteeDraft {
  const factory LoanGuaranteeDraft({
    required String accountId,
    required int amountMinor,
  }) = _LoanGuaranteeDraft;
}
