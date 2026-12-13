import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/domain/card_cycle.dart';
import 'package:finan_app/features/dashboard/domain/net_worth.dart';
import 'package:flutter_test/flutter_test.dart';

AccountWithBalance _card(String id, {int balance = -50000, int? paymentDueDay = 25}) =>
    AccountWithBalance(
      account: Account(
        id: id,
        name: 'Visa $id',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026),
        statementDay: 10,
        paymentDueDay: paymentDueDay,
      ),
      balanceMinor: balance,
    );

CardCycleView _cycle(String id, {required int due, DateTime? dueOn}) => CardCycleView(
  accountId: id,
  lastStatementOn: DateTime(2026, 12, 10),
  nextStatementOn: DateTime(2027, 1, 10),
  dueOn: dueOn,
  balanceAtStatementMinor: -due,
  spentSinceStatementMinor: 0,
  dueFromStatementMinor: due,
);

void main() {
  final today = DateTime(2026, 12, 12);

  test('card with nothing due from last statement is not listed despite negative balance', () {
    final list = upcomingCardPayments(
      [_card('a')],
      {'a': _cycle('a', due: 0, dueOn: DateTime(2026, 12, 25))},
      today,
    );
    expect(list, isEmpty);
  });

  test('lists cards with amount due and a due date, soonest first', () {
    final list = upcomingCardPayments(
      [_card('a'), _card('b'), _card('c'), _card('d', paymentDueDay: null)],
      {
        'a': _cycle('a', due: 9000, dueOn: DateTime(2026, 12, 25)),
        'b': _cycle('b', due: 4000, dueOn: DateTime(2026, 12, 14)),
        'c': _cycle('c', due: 100), // no due date: not payable
        'd': _cycle('d', due: 100),
      },
      today,
    );
    expect(list.map((p) => p.card.account.id), ['b', 'a']);
    expect(list.map((p) => p.daysLeft), [2, 13]);
    expect(list.map((p) => p.dueMinor), [4000, 9000]);
  });
}
