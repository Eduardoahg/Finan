import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/savings_profile.dart';
import '../domain/savings_validator.dart';

/// Spanish labels and formats shared by the savings widgets.
extension SavingsLabels on AppLocalizations {
  String institutionLabel(SavingsInstitution i) => switch (i) {
    SavingsInstitution.bank => savingsInstitutionBank,
    SavingsInstitution.association => savingsInstitutionAssociation,
    SavingsInstitution.cooperative => savingsInstitutionCooperative,
    SavingsInstitution.other => savingsInstitutionOther,
  };

  String kindLabel(SavingsKind k) => switch (k) {
    SavingsKind.demand => savingsKindDemand,
    SavingsKind.contributions => savingsKindContributions,
    SavingsKind.programmed => savingsKindProgrammed,
    SavingsKind.christmas => savingsKindChristmas,
    SavingsKind.certificate => savingsKindCertificate,
  };

  String compoundingLabel(Compounding c) => switch (c) {
    Compounding.none => savingsCompoundingNone,
    Compounding.monthly => savingsCompoundingMonthly,
    Compounding.quarterly => savingsCompoundingQuarterly,
    Compounding.annual => savingsCompoundingAnnual,
    Compounding.atMaturity => savingsCompoundingAtMaturity,
  };

  /// UI text for a savings validation error key (from `SavingsValidator` or
  /// the repository). [rateFromDuplicate]: the date came from a picker, so a
  /// `rateFrom` error means another rate already starts that day.
  String savingsError(String key, {bool rateFromDuplicate = false}) => switch (key) {
    'account' => savingsErrorAccount,
    'rate' => savingsErrorRate,
    'rateFrom' => rateFromDuplicate ? savingsErrorRateDuplicate : savingsErrorRateFrom,
    'withholding' => savingsErrorWithholding,
    'compounding' => savingsErrorCompounding,
    'term' => savingsErrorTerm(SavingsValidator.maxTermMonths),
    'penalty' => savingsErrorPenalty,
    'payoutAccount' => savingsErrorPayoutAccount,
    'lockedUntil' => savingsErrorLockedUntil,
    'dayCount' => savingsErrorDayCount,
    'startOn' => savingsErrorStartOn,
    _ => savingsErrorGeneric,
  };
}

/// Formats for rates and stored dates.
abstract final class SavingsFormat {
  /// 650 -> "6,50 %". Integer math only.
  static String percent(int bp) {
    final frac = (bp % 100).toString().padLeft(2, '0');
    return '${bp ~/ 100},$frac %';
  }

  /// 650 -> "6,50": the editable form of [percent].
  static String percentInput(int bp) => '${bp ~/ 100},${(bp % 100).toString().padLeft(2, '0')}';

  /// "2026-12-10" -> "10 dic 2026".
  static String date(String iso) => LocalDates.short(LocalDates.parse(iso));

  /// "2026-07" -> "Julio 2026".
  static String month(String yearMonth) => LocalDates.monthYear(LocalDates.parse('$yearMonth-01'));
}
