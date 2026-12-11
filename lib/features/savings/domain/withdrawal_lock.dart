import 'interest_engine.dart';
import 'savings_profile.dart';

/// Why taking money out of a savings account on a given day goes against
/// its terms. The app only warns: the user may record it anyway.
sealed class SavingsLockReason {
  const SavingsLockReason();

  /// Contributions to a cooperative: never withdrawable.
  const factory SavingsLockReason.contributions() = LockedContributions;

  /// Programmed savings locked until [until] (`YYYY-MM-DD`).
  const factory SavingsLockReason.programmed(String until) = LockedProgrammed;

  /// Certificate whose term in effect matures on [maturityOn].
  const factory SavingsLockReason.certificate(String maturityOn) = LockedCertificate;
}

final class LockedContributions extends SavingsLockReason {
  const LockedContributions();

  @override
  bool operator ==(Object other) => other is LockedContributions;

  @override
  int get hashCode => (LockedContributions).hashCode;
}

final class LockedProgrammed extends SavingsLockReason {
  const LockedProgrammed(this.until);
  final String until;

  @override
  bool operator ==(Object other) => other is LockedProgrammed && other.until == until;

  @override
  int get hashCode => Object.hash(LockedProgrammed, until);
}

final class LockedCertificate extends SavingsLockReason {
  const LockedCertificate(this.maturityOn);
  final String maturityOn;

  @override
  bool operator ==(Object other) => other is LockedCertificate && other.maturityOn == maturityOn;

  @override
  int get hashCode => Object.hash(LockedCertificate, maturityOn);
}

abstract final class WithdrawalLock {
  /// The lock that applies to a withdrawal dated [date] (`YYYY-MM-DD`), or
  /// null when the account has no profile or nothing locks it that day.
  static SavingsLockReason? reason(SavingsProfile? profile, String date) {
    if (profile == null) return null;
    switch (profile.kind) {
      case SavingsKind.contributions:
        return const SavingsLockReason.contributions();
      case SavingsKind.programmed:
        final until = profile.lockedUntil;
        return until != null && date.compareTo(until) < 0
            ? SavingsLockReason.programmed(until)
            : null;
      case SavingsKind.certificate:
        final maturity = _maturityInEffect(profile, date);
        return maturity != null && date.compareTo(maturity) < 0
            ? SavingsLockReason.certificate(maturity)
            : null;
      case SavingsKind.demand:
      case SavingsKind.christmas:
        return null;
    }
  }

  /// Same rule as the certificate card ([CertificateMath.termInEffect]):
  /// with auto-renew, a maturity day already belongs to the next term.
  static String? _maturityInEffect(SavingsProfile profile, String date) {
    final maturity = profile.maturityOn;
    final term = profile.termMonths;
    if (maturity == null) return null;
    if (term == null || term < 1) return maturity;
    return CertificateMath.termInEffect(
      maturityOn: maturity,
      termMonths: term,
      autoRenew: profile.autoRenew == true,
      date: date,
    );
  }
}
