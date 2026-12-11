import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/domain/withdrawal_lock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SavingsProfile profile(
    SavingsKind kind, {
    String? lockedUntil,
    String? maturityOn,
    bool? autoRenew,
    int? termMonths,
  }) => SavingsProfile(
    id: 'p',
    accountId: 'a',
    institution: SavingsInstitution.cooperative,
    kind: kind,
    compounding: kind == SavingsKind.christmas ? Compounding.none : Compounding.monthly,
    lockedUntil: lockedUntil,
    startOn: kind == SavingsKind.certificate ? '2026-01-15' : null,
    termMonths: termMonths,
    maturityOn: maturityOn,
    autoRenew: autoRenew,
  );

  test('sin perfil o a la vista: sin bloqueo', () {
    expect(WithdrawalLock.reason(null, '2026-12-10'), isNull);
    expect(WithdrawalLock.reason(profile(SavingsKind.demand), '2026-12-10'), isNull);
    expect(WithdrawalLock.reason(profile(SavingsKind.christmas), '2026-12-10'), isNull);
  });

  test('aportaciones siempre bloquea', () {
    final p = profile(SavingsKind.contributions);
    expect(WithdrawalLock.reason(p, '2026-12-10'), const SavingsLockReason.contributions());
    expect(WithdrawalLock.reason(p, '2099-01-01'), const SavingsLockReason.contributions());
  });

  test('programado solo antes de lockedUntil', () {
    final p = profile(SavingsKind.programmed, lockedUntil: '2027-03-01');
    expect(
      WithdrawalLock.reason(p, '2027-02-28'),
      const SavingsLockReason.programmed('2027-03-01'),
    );
    expect(WithdrawalLock.reason(p, '2027-03-01'), isNull);
    expect(WithdrawalLock.reason(p, '2027-04-01'), isNull);
    expect(WithdrawalLock.reason(profile(SavingsKind.programmed), '2027-01-01'), isNull);
  });

  test('certificado solo antes del vencimiento', () {
    final p = profile(
      SavingsKind.certificate,
      maturityOn: '2027-01-15',
      termMonths: 12,
      autoRenew: false,
    );
    expect(
      WithdrawalLock.reason(p, '2027-01-14'),
      const SavingsLockReason.certificate('2027-01-15'),
    );
    expect(WithdrawalLock.reason(p, '2027-01-15'), isNull);
    expect(WithdrawalLock.reason(p, '2027-06-01'), isNull);
  });

  test('certificado con renovación: el día de vencer ya corre (y bloquea) el plazo nuevo', () {
    final p = profile(
      SavingsKind.certificate,
      maturityOn: '2027-01-15',
      termMonths: 6,
      autoRenew: true,
    );
    expect(
      WithdrawalLock.reason(p, '2027-01-14'),
      const SavingsLockReason.certificate('2027-01-15'),
    );
    expect(
      WithdrawalLock.reason(p, '2027-01-15'),
      const SavingsLockReason.certificate('2027-07-15'),
    );
    expect(
      WithdrawalLock.reason(p, '2027-07-15'),
      const SavingsLockReason.certificate('2028-01-15'),
    );
  });
}
