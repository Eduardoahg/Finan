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
}
