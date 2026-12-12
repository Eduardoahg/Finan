import '../../../l10n/app_localizations.dart';
import '../domain/loan.dart';

/// Spanish labels for the loan enums.
extension LoanLabels on AppLocalizations {
  String methodLabel(InterestMethod m) => switch (m) {
    InterestMethod.none => loanMethodNone,
    InterestMethod.flat => loanMethodFlat,
    InterestMethod.french => loanMethodFrench,
    InterestMethod.interestOnly => loanMethodInterestOnly,
  };

  String frequencyLabel(LoanFrequency f) => switch (f) {
    LoanFrequency.weekly => loanFrequencyWeekly,
    LoanFrequency.biweekly => loanFrequencyBiweekly,
    LoanFrequency.monthly => loanFrequencyMonthly,
    LoanFrequency.custom => loanFrequencyCustom,
  };

  String lateFeeKindLabel(LateFeeKind k) => switch (k) {
    LateFeeKind.none => loanLateKindNone,
    LateFeeKind.percent => loanLateKindPercent,
    LateFeeKind.fixed => loanLateKindFixed,
  };

  String collateralLabel(CollateralKind k) => switch (k) {
    CollateralKind.none => loanCollateralNone,
    CollateralKind.property => loanCollateralProperty,
    CollateralKind.vehicle => loanCollateralVehicle,
    CollateralKind.savings => loanCollateralSavings,
    CollateralKind.other => loanCollateralOther,
  };

  String insuranceKindLabel(InsuranceKind k) => switch (k) {
    InsuranceKind.life => loanInsuranceKindLife,
    InsuranceKind.fire => loanInsuranceKindFire,
    InsuranceKind.vehicle => loanInsuranceKindVehicle,
    InsuranceKind.other => loanInsuranceKindOther,
  };
}
