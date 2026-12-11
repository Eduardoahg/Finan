import 'package:finan_app/features/savings/domain/certificate_summary.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rates = RateSchedule(const [
    SavingsRate(id: 'r', accountId: 'a', rateBp: 600, effectiveOn: '2026-01-01'),
  ]);

  SavingsProfile cert({
    bool autoRenew = false,
    CertificatePayout payout = CertificatePayout.reinvest,
  }) => SavingsProfile(
    id: 'p',
    accountId: 'a',
    institution: SavingsInstitution.bank,
    kind: SavingsKind.certificate,
    compounding: Compounding.atMaturity,
    startOn: '2026-01-01',
    termMonths: 12,
    maturityOn: '2027-01-01',
    autoRenew: autoRenew,
    payout: payout,
    payoutAccountId: payout == CertificatePayout.account ? 'b' : null,
    earlyPenaltyBp: 5000,
  );

  test('plazo vigente: bruto, retención y neto a mano (base 360, 365 días)', () {
    final s = CertificateSummary.of(
      profile: cert(),
      principalMinor: 10000000,
      rates: rates,
      today: '2026-12-10',
    )!;
    // 10 000 000 × 600 × 365 / (10 000 × 360) = 608 333.33 -> 608 333.
    expect(s.atMaturity.grossMinor, 608333);
    expect(s.atMaturity.withholdingMinor, 60833);
    expect(s.atMaturity.netMinor, 547500);
    expect(s.daysLeft, 22);
    expect(s.renewed, isFalse);
    // 343 days earned (1 Jan..9 Dec): 571 666.67 -> 571 667. Penalty 50 %:
    // 285 833.5 -> 285 834 (half-even), 285 833 left; 10 % withheld: 28 583.
    expect(s.cancelNetMinor, 285833 - 28583);
  });

  test('día de vencimiento: sin renovación queda vencido; con renovación empieza el plazo nuevo', () {
    final plain = CertificateSummary.of(
      profile: cert(),
      principalMinor: 10000000,
      rates: rates,
      today: '2027-01-01',
    )!;
    expect(plain.matured, isTrue);
    expect(plain.renewed, isFalse);
    expect(plain.daysLeft, 0);

    final dayBefore = CertificateSummary.of(
      profile: cert(autoRenew: true),
      principalMinor: 10000000,
      rates: rates,
      today: '2026-12-31',
    )!;
    expect(dayBefore.renewed, isFalse);
    expect(dayBefore.maturityOn, '2027-01-01');

    final renewed = CertificateSummary.of(
      profile: cert(autoRenew: true),
      principalMinor: 10000000,
      rates: rates,
      today: '2027-01-01',
    )!;
    expect(renewed.renewed, isTrue);
    expect(renewed.matured, isFalse);
    expect(renewed.termStart, '2027-01-01');
    expect(renewed.maturityOn, '2028-01-01');
    expect(renewed.principalMinor, 10547500);
  });

  test('vencido sin renovación: días negativos', () {
    final s = CertificateSummary.of(
      profile: cert(),
      principalMinor: 10000000,
      rates: rates,
      today: '2027-01-05',
    )!;
    expect(s.maturityOn, '2027-01-01');
    expect(s.daysLeft, -4);
    expect(s.matured, isTrue);
  });

  test('renovación automática: reinvertir suma el neto; pagar a cuenta conserva el principal', () {
    final reinvest = CertificateSummary.of(
      profile: cert(autoRenew: true),
      principalMinor: 10000000,
      rates: rates,
      today: '2027-02-01',
    )!;
    expect(reinvest.renewed, isTrue);
    expect(reinvest.termStart, '2027-01-01');
    expect(reinvest.maturityOn, '2028-01-01');
    expect(reinvest.principalMinor, 10547500);

    final paid = CertificateSummary.of(
      profile: cert(autoRenew: true, payout: CertificatePayout.account),
      principalMinor: 10000000,
      rates: rates,
      today: '2027-01-01',
    )!;
    expect(paid.termStart, '2027-01-01');
    expect(paid.principalMinor, 10000000);
  });

  test('ciclo navideño: inicio, entrega y acumulado simple', () {
    expect(ChristmasCycle.start(today: '2026-06-01', openingDate: '2025-03-05'), '2026-01-01');
    expect(ChristmasCycle.start(today: '2026-06-01', openingDate: '2026-03-05'), '2026-03-05');
    expect(ChristmasCycle.start(today: '2026-12-16', openingDate: '2026-03-05'), isNull);
    expect(ChristmasCycle.deliverOn('2026-12-15'), '2026-12-15');
    expect(ChristmasCycle.deliverOn('2026-12-16'), '2027-12-15');
    final net = ChristmasCycle.accruedNet(
      openingBalanceMinor: 100000,
      changes: const [],
      from: '2026-01-01',
      today: '2026-01-10',
      rates: RateSchedule(const [
        SavingsRate(id: 'r', accountId: 'a', rateBp: 3600, effectiveOn: '2026-01-01'),
      ]),
      terms: const InterestTerms(compounding: Compounding.none, kind: SavingsKind.christmas),
    );
    // 100 000 × 3600 × 10 / 3 600 000 = 1000 gross, 900 net.
    expect(net, 900);
  });
}
