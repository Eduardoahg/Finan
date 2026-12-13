import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/dashboard/domain/net_worth.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_notice_builder.dart';
import 'package:flutter_test/flutter_test.dart';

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

Loan _loan(String id, {String name = 'Moto', LoanStatus status = LoanStatus.active}) => Loan(
  id: id,
  name: name,
  direction: LoanDirection.payable,
  accountId: 'acc-$id',
  principalMinor: 987654321,
  currencyCode: 'DOP',
  interestRateBp: 0,
  interestMethod: InterestMethod.none,
  startOn: '2026-01-01',
  frequency: LoanFrequency.monthly,
  status: status,
  remainingPrincipalMinor: 987654321,
);

LoanInstallment _inst(
  String id,
  String loanId,
  String dueOn, {
  InstallmentStatus status = InstallmentStatus.due,
}) => LoanInstallment(
  id: id,
  loanId: loanId,
  seq: 1,
  dueOn: dueOn,
  principalMinor: 123456789,
  interestMinor: 0,
  status: status,
);

UpcomingPayment _card(String id, DateTime due, DateTime today) => (
  card: AccountWithBalance(
    account: Account(
      id: id,
      name: 'Visa',
      type: AccountType.creditCard,
      currencyCode: 'DOP',
      openingBalanceMinor: 0,
      openingDate: DateTime(2026),
      paymentDueDay: due.day,
    ),
    balanceMinor: -555000,
  ),
  dueOn: due,
  daysLeft: due.difference(today).inDays,
  dueMinor: 555000,
);

void main() {
  final now = DateTime(2026, 12, 10, 8);
  final texts = _Texts();

  test('installment gets notices 5 days before and on the due day at 09:00', () {
    final r = LoanNoticeBuilder.build(
      open: [(_loan('l1'), _inst('i1', 'l1', '2026-12-20'))],
      cards: const [],
      now: now,
      texts: texts,
    );
    expect(r.loans.map((n) => n.at), [DateTime(2026, 12, 15, 9), DateTime(2026, 12, 20, 9)]);
    expect(r.loans.map((n) => n.title), ['SOON', 'TODAY']);
    expect(r.loans.first.body, 'Moto|20 dic 2026');
  });

  test('past notices are not scheduled', () {
    final r = LoanNoticeBuilder.build(
      open: [(_loan('l1'), _inst('i1', 'l1', '2026-12-12'))],
      cards: const [],
      now: now,
      texts: texts,
    );
    expect(r.loans.map((n) => n.title), ['TODAY']);
    final past = LoanNoticeBuilder.build(
      open: [(_loan('l1'), _inst('i1', 'l1', '2026-12-01'))],
      cards: const [],
      now: now,
      texts: texts,
    );
    expect(past.loans, isEmpty);
  });

  test('paid installments and inactive loans get none; resync drops paid', () {
    final loan = _loan('l1');
    List<dynamic> run(List<(Loan, LoanInstallment)> open) =>
        LoanNoticeBuilder.build(open: open, cards: const [], now: now, texts: texts).loans;
    expect(run([(loan, _inst('i1', 'l1', '2026-12-20'))]), hasLength(2));
    // After payment the open list no longer holds it.
    expect(run(const []), isEmpty);
    expect(run([(loan, _inst('i1', 'l1', '2026-12-20', status: InstallmentStatus.paid))]), isEmpty);
    expect(run([(_loan('l2', status: LoanStatus.paid), _inst('i2', 'l2', '2026-12-20'))]), isEmpty);
    expect(
      run([(loan, _inst('i1', 'l1', '2026-12-20', status: InstallmentStatus.partial))]),
      hasLength(2),
    );
  });

  test('ids are stable and distinct, never colliding across sources', () {
    List<int> ids() {
      final r = LoanNoticeBuilder.build(
        open: [
          (_loan('l1'), _inst('i1', 'l1', '2026-12-20')),
          (_loan('l1'), _inst('i2', 'l1', '2027-01-20')),
        ],
        cards: [_card('c1', DateTime(2026, 12, 28), DateTime(2026, 12, 10))],
        now: now,
        texts: texts,
      );
      return [...r.loans, ...r.cards].map((n) => n.id).toList();
    }

    final a = ids();
    expect(a, hasLength(6));
    expect(a.toSet(), hasLength(6));
    expect(ids(), a);
  });

  test('card notice 5 days before and on due day, no amount in body', () {
    final r = LoanNoticeBuilder.build(
      open: [(_loan('l1'), _inst('i1', 'l1', '2026-12-20'))],
      cards: [_card('c1', DateTime(2026, 12, 28), DateTime(2026, 12, 10))],
      now: now,
      texts: texts,
    );
    expect(r.cards.map((n) => n.at), [DateTime(2026, 12, 23, 9), DateTime(2026, 12, 28, 9)]);
    expect(r.cards.map((n) => n.title), ['CARD', 'CARDTODAY']);
    expect(r.cards.first.body, 'Visa|28 dic 2026');
    for (final n in [...r.loans, ...r.cards]) {
      for (final amount in ['987654321', '123456789', '555000', '5,550', '9,876,543']) {
        expect(n.title.contains(amount) || n.body.contains(amount), isFalse);
      }
    }
  });

  test('card due within 5 days: only the due-day notice is left; past due: none', () {
    final r = LoanNoticeBuilder.build(
      open: const [],
      cards: [_card('c1', DateTime(2026, 12, 13), DateTime(2026, 12, 10))],
      now: now,
      texts: texts,
    );
    expect(r.cards.map((n) => n.at), [DateTime(2026, 12, 13, 9)]);
    final past = LoanNoticeBuilder.build(
      open: const [],
      cards: [_card('c1', DateTime(2026, 12, 5), DateTime(2026, 12, 10))],
      now: now,
      texts: texts,
    );
    expect(past.cards, isEmpty);
  });
}
