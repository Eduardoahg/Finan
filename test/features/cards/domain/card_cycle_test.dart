import 'package:finan_app/features/cards/domain/card_cycle.dart';
import 'package:flutter_test/flutter_test.dart';

CardMovement _charge(String on, int amount) =>
    (occurredOn: on, amountMinor: amount, isCharge: true);

CardMovement _payment(String on, int amount) =>
    (occurredOn: on, amountMinor: amount, isCharge: false);

void main() {
  group('cardCycleDates', () {
    test('statement day 31 in February uses Feb 28/29', () {
      final d = cardCycleDates(statementDay: 31, paymentDueDay: 20, today: DateTime(2026, 3, 5));
      expect(d.lastStatementOn, DateTime(2026, 2, 28));
      expect(d.nextStatementOn, DateTime(2026, 3, 31));
      final leap = cardCycleDates(statementDay: 31, paymentDueDay: 20, today: DateTime(2028, 3, 5));
      expect(leap.lastStatementOn, DateTime(2028, 2, 29));
      // Feb 27: the Feb cut (28) is still ahead, so the last cut is Jan 31.
      final before = cardCycleDates(
        statementDay: 31,
        paymentDueDay: 20,
        today: DateTime(2026, 2, 27),
      );
      expect(before.lastStatementOn, DateTime(2026, 1, 31));
      expect(before.nextStatementOn, DateTime(2026, 2, 28));
    });

    test('statement day today counts as the last statement', () {
      final d = cardCycleDates(statementDay: 10, paymentDueDay: 25, today: DateTime(2026, 12, 10));
      expect(d.lastStatementOn, DateTime(2026, 12, 10));
      expect(d.nextStatementOn, DateTime(2027, 1, 10));
      expect(d.dueOn, DateTime(2026, 12, 25));
    });

    test('due date in the next month when paymentDueDay < statementDay', () {
      final d = cardCycleDates(statementDay: 25, paymentDueDay: 10, today: DateTime(2026, 12, 28));
      expect(d.lastStatementOn, DateTime(2026, 12, 25));
      expect(d.dueOn, DateTime(2027, 1, 10));
      // Same day as the cut is not "after" the cut.
      final same = cardCycleDates(
        statementDay: 25,
        paymentDueDay: 25,
        today: DateTime(2026, 12, 28),
      );
      expect(same.dueOn, DateTime(2027, 1, 25));
    });

    test('no paymentDueDay gives no due date', () {
      final d = cardCycleDates(
        statementDay: 10,
        paymentDueDay: null,
        today: DateTime(2026, 12, 12),
      );
      expect(d.dueOn, isNull);
    });
  });

  group('computeCardCycle', () {
    final dates = cardCycleDates(
      statementDay: 10,
      paymentDueDay: 25,
      today: DateTime(2026, 12, 15),
    );

    test('charge on statement day belongs to the closed cycle', () {
      final c = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: -10000,
        sinceStatement: [_charge('2026-12-10', 3000), _charge('2026-12-11', 500)],
      );
      expect(c.spentSinceStatementMinor, 500);
      expect(c.dueFromStatementMinor, 10000);
    });

    test('due from statement subtracts payments after the statement, never negative', () {
      final partial = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: -10000,
        sinceStatement: [_payment('2026-12-12', 4000)],
      );
      expect(partial.dueFromStatementMinor, 6000);
      final over = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: -10000,
        sinceStatement: [_payment('2026-12-12', 25000)],
      );
      expect(over.dueFromStatementMinor, 0);
      final credit = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: 700,
        sinceStatement: const [],
      );
      expect(credit.dueFromStatementMinor, 0);
    });

    test('spent since statement sums charges after the statement only', () {
      final c = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: -10000,
        sinceStatement: [
          _charge('2026-12-09', 999),
          _charge('2026-12-11', 1500),
          _charge('2026-12-14', 250),
          _payment('2026-12-12', 4000),
        ],
      );
      expect(c.spentSinceStatementMinor, 1750);
    });
  });
}
