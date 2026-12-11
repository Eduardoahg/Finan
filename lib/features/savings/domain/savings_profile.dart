import 'package:freezed_annotation/freezed_annotation.dart';

part 'savings_profile.freezed.dart';

enum SavingsInstitution { bank, association, cooperative, other }

enum SavingsKind { demand, contributions, programmed, christmas, certificate }

/// [none] = simple interest (never added to the balance that earns).
enum Compounding { none, monthly, quarterly, annual, atMaturity }

enum CertificatePayout { reinvest, account }

/// One entry of an account's nominal annual rate history. Dates are local
/// `YYYY-MM-DD` strings.
@freezed
abstract class SavingsRate with _$SavingsRate {
  const factory SavingsRate({
    required String id,
    required String accountId,
    required int rateBp,
    required String effectiveOn,
  }) = _SavingsRate;
}

/// Yield settings of a `savings` account. Certificate fields are non-null
/// if and only if [kind] is [SavingsKind.certificate].
@freezed
abstract class SavingsProfile with _$SavingsProfile {
  const factory SavingsProfile({
    required String id,
    required String accountId,
    required SavingsInstitution institution,
    required SavingsKind kind,
    required Compounding compounding,
    @Default(360) int dayCount,
    @Default(1000) int withholdingBp,
    String? lockedUntil,
    String? startOn,
    int? termMonths,
    String? maturityOn,
    bool? autoRenew,
    CertificatePayout? payout,
    String? payoutAccountId,
    int? earlyPenaltyBp,
  }) = _SavingsProfile;
}

/// User input for creating/editing a profile. [maturityOn] is derived from
/// [startOn] and [termMonths], so it is not part of the draft.
@freezed
abstract class SavingsProfileDraft with _$SavingsProfileDraft {
  const factory SavingsProfileDraft({
    String? id,
    required String accountId,
    required SavingsInstitution institution,
    required SavingsKind kind,
    required Compounding compounding,
    @Default(360) int dayCount,
    @Default(1000) int withholdingBp,
    String? lockedUntil,
    String? startOn,
    int? termMonths,
    bool? autoRenew,
    CertificatePayout? payout,
    String? payoutAccountId,
    int? earlyPenaltyBp,
    required int initialRateBp,
    required String initialRateFrom,
  }) = _SavingsProfileDraft;
}

/// Default compounding and withholding for a new profile.
abstract final class SavingsDefaults {
  static ({Compounding compounding, int withholdingBp}) forInstitution(
    SavingsInstitution institution,
    SavingsKind kind,
  ) {
    final compounding = switch (kind) {
      SavingsKind.christmas => Compounding.none,
      SavingsKind.certificate => Compounding.atMaturity,
      _ => Compounding.monthly,
    };
    return (compounding: compounding, withholdingBp: 1000);
  }
}
