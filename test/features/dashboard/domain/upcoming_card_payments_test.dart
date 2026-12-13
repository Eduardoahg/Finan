import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/domain/card_cycle.dart';
import 'package:finan_app/features/dashboard/domain/net_worth.dart';
import 'package:finan_app/features/loans/domain/loan_notice_builder.dart';
import 'package:flutter_test/flutter_test.dart';

AccountWithBalance _card(
  String id, {
  int balance = -50000,
  int? paymentDueDay = 25,
  int? statementDay = 10,
}) => AccountWithBalance(
  account: Account(
    id: id,
    name: 'Visa $id',
    type: AccountType.creditCard,
    currencyCode: 'DOP',
    openingBalanceMinor: 0,
    openingDate: DateTime(2026),
    statementDay: statementDay,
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

class _Texts implements LoanNoticeTexts {
  @override
  String installmentSoonTitle() => 'SOON';
  @override
  String installmentTodayTitle() => 'TODAY';
  @override
  String installmentBody(String loanName, String date) => '$loanName|$date';
  @override
  String cardSoonTitle() => 'CARD';
  @override
  String cardTodayTitle() => 'CARDTODAY';
  @override
  String cardBody(String cardName, String date) => '$cardName|$date';
}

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

  test('card with a payment day but no statement day keeps the balance rule', () {
    final list = upcomingCardPayments(
      [
        _card('only-due', statementDay: null, paymentDueDay: 20),
        _card('no-debt', statementDay: null, paymentDueDay: 20, balance: 0),
        _card('no-days', statementDay: null, paymentDueDay: null),
        // Both days but no cycle computed: the cycle rule, not listed.
        _card('both'),
      ],
      const {},
      today,
    );
    expect(list.map((p) => p.card.account.id), ['only-due']);
    expect(list.single.dueOn, DateTime(2026, 12, 20));
    expect(list.single.daysLeft, 8);
    expect(list.single.dueMinor, 50000);

    final notices = LoanNoticeBuilder.build(
      open: const [],
      cards: list,
      now: DateTime(2026, 12, 12, 8),
      texts: _Texts(),
    );
    expect(notices.cards, isNotEmpty);
    expect(notices.cards.every((n) => n.body.startsWith('Visa only-due|')), isTrue);
  });
}
