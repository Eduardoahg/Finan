import 'package:finan_app/features/savings/domain/christmas_cycle.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
