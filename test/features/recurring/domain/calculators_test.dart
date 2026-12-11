import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/recurring/domain/annual_cost_calculator.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/price_change_detector.dart';
import 'package:finan_app/features/recurring/domain/projection_calculator.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/recurring/domain/scheduled_movement.dart';
import 'package:finan_app/features/recurring/domain/upcoming_aggregator.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

RecurringRule _rule(
  String id, {
  TransactionKind kind = TransactionKind.expense,
  String accountId = 'a1',
  String? toAccountId,
  int amount = 1000,
  String currency = 'DOP',
  int? toAmount,
  String? categoryId,
  RecurrenceFrequency freq = RecurrenceFrequency.monthly,
  String start = '2027-01-05',
  int? byMonthDay,
  String? nextDueOn,
  RecurringStatus status = RecurringStatus.active,
  RecurringMode mode = RecurringMode.autoPost,
}) =>
    RecurringRule(
      id: id,
      name: id,
      kind: kind,
      accountId: accountId,
      toAccountId: toAccountId,
      amountMinor: amount,
      currencyCode: currency,
      toAmountMinor: toAmount,
      categoryId: categoryId,
      schedule: RecurringSchedule(
        frequency: freq,
        startOn: start,
        byMonthDay: byMonthDay,
      ),
      occurrenceCount: 0,
      nextDueOn: nextDueOn ?? start,
      mode: mode,
      status: status,
    );

TransactionEntry _tx(
  TransactionKind kind,
  DateTime at,
  int amount, {
  String accountId = 'a1',
  String? toAccountId,
  int? toAmount,
}) =>
    TransactionEntry(
      id: 't',
      kind: kind,
      status: TransactionStatus.cleared,
      occurredAt: at,
      accountId: accountId,
      amountMinor: amount,
      currencyCode: 'DOP',
      fxRateE8: 100000000,
      baseAmountMinor: amount,
      origin: TransactionOrigin.manual,
      toAccountId: toAccountId,
      toAmountMinor: toAmount,
    );

ProjectionAccount _acc(int bal, {AccountType type = AccountType.checking, String cur = 'DOP'}) =>
    ProjectionAccount(currencyCode: cur, balanceMinor: bal, type: type);

int _on(AccountProjection p, String date) =>
    p.daily.firstWhere((e) => e.date == date).balanceMinor;

void main() {
  const today = '2027-01-01';

  group('ProjectionCalculator', () {
    test('DOP rent monthly + payroll twice a month: exact balances days 0/15/30', () {
      final rent = _rule('rent', amount: 30000, start: '2027-01-05');
      final pay15 = _rule('p15',
          kind: TransactionKind.income, amount: 50000, start: '2027-01-15');
      final payEnd = _rule('pe',
          kind: TransactionKind.income,
          amount: 50000,
          start: '2027-01-31',
          byMonthDay: -1);
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(100000)},
        rules: [rent, pay15, payEnd],
        pending: const [],
        futureDated: const [],
        today: today,
      )['a1']!;
      expect(r.daily.length, 90);
      expect(r.daily[0], (date: '2027-01-01', balanceMinor: 100000));
      expect(r.daily[15].date, '2027-01-16');
      expect(r.daily[15].balanceMinor, 120000);
      expect(r.daily[30].date, '2027-01-31');
      expect(r.daily[30].balanceMinor, 170000);
      expect(r.firstNegativeOn, isNull);
    });

    test('firstNegativeOn is the first day closing below zero', () {
      final rent = _rule('rent', amount: 30000, start: '2027-01-05');
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(20000)},
        rules: [rent],
        pending: const [],
        futureDated: const [],
        today: today,
      )['a1']!;
      expect(r.firstNegativeOn, '2027-01-05');
      expect(_on(r, '2027-01-05'), -10000);
    });

    test('negative credit card / loan accounts never alert', () {
      final rent = _rule('rent', amount: 30000, accountId: 'c');
      for (final t in [
        AccountType.creditCard,
        AccountType.loanPayable,
        AccountType.loanReceivable,
      ]) {
        final r = ProjectionCalculator.project(
          accounts: {'c': _acc(-5000, type: t)},
          rules: [rent],
          pending: const [],
          futureDated: const [],
          today: today,
        )['c']!;
        expect(r.firstNegativeOn, isNull, reason: t.name);
        expect(_on(r, '2027-01-05'), -35000);
      }
    });

    test('transfer debits source and credits toAmountMinor in other currency', () {
      final tr = _rule('tr',
          kind: TransactionKind.transfer,
          amount: 10000,
          toAccountId: 'usd',
          toAmount: 17,
          start: '2027-01-03');
      final out = ProjectionCalculator.project(
        accounts: {'a1': _acc(50000), 'usd': _acc(100, cur: 'USD')},
        rules: [tr],
        pending: const [],
        futureDated: const [],
        today: today,
      );
      expect(_on(out['a1']!, '2027-01-03'), 40000);
      expect(_on(out['usd']!, '2027-01-02'), 100);
      expect(_on(out['usd']!, '2027-01-03'), 117);
    });

    test('future-dated saved transaction is not counted twice', () {
      // Balance 100000 already includes a -30000 expense dated Jan 10.
      final fut = _tx(TransactionKind.expense, DateTime(2027, 1, 10), 30000);
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(100000)},
        rules: const [],
        pending: const [],
        futureDated: [fut],
        today: today,
      )['a1']!;
      expect(r.daily[0].balanceMinor, 130000);
      expect(_on(r, '2027-01-09'), 130000);
      expect(_on(r, '2027-01-10'), 100000);
      expect(_on(r, '2027-03-31'), 100000);
    });

    test('pending occurrence is applied today with the rule amount', () {
      final rule = _rule('rent',
          amount: 30000, start: '2026-12-28', nextDueOn: '2027-01-28');
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(100000)},
        rules: [rule],
        pending: const [
          PendingOccurrence(
            ruleId: 'rent',
            dueOn: '2026-12-28',
            enteredOn: '2026-12-28',
            reason: PendingReason.awaitingConfirmation,
            noticesSent: 0,
          ),
        ],
        futureDated: const [],
        today: today,
      )['a1']!;
      expect(r.daily[0].balanceMinor, 70000);
      expect(_on(r, '2027-01-27'), 70000);
      expect(_on(r, '2027-01-28'), 40000);
    });

    test('open pending item that is still the rule head is counted once', () {
      // The repository keeps nextDueOn on the open item until it resolves.
      final rule = _rule('rent',
          amount: 30000, start: '2026-12-28', nextDueOn: '2026-12-28');
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(100000)},
        rules: [rule],
        pending: const [
          PendingOccurrence(
            ruleId: 'rent',
            dueOn: '2026-12-28',
            enteredOn: '2026-12-28',
            reason: PendingReason.awaitingConfirmation,
            noticesSent: 0,
          ),
        ],
        futureDated: const [],
        today: today,
      )['a1']!;
      expect(r.daily[0].balanceMinor, 70000);
      expect(_on(r, '2027-01-27'), 70000);
      expect(_on(r, '2027-01-28'), 40000);
    });

    test('paused rules are ignored', () {
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(100000)},
        rules: [_rule('x', status: RecurringStatus.paused)],
        pending: const [],
        futureDated: const [],
        today: today,
      )['a1']!;
      expect(r.daily.every((e) => e.balanceMinor == 100000), isTrue);
    });
  });

  group('AnnualCostCalculator', () {
    test('JPY (exp 0) 1200 x 12 = 14400', () {
      final rule = _rule('j', amount: 1200, currency: 'JPY', start: '2027-01-05');
      final s = AnnualCostCalculator.compute(
        rules: [rule],
        today: today,
        baseCurrency: 'JPY',
        latestRatesToBase: const {},
      );
      expect(s.items.single.annualMinor, 14400);
      expect(s.items.single.annualBaseMinor, 14400);
      expect(s.totalBaseMinor, 14400);
    });

    test('KWD (exp 3) converted to DOP half-even', () {
      // 1 KWD = 195.5 DOP; 12 minor KWD = 0.012 KWD x 195.5 = 2.346 DOP -> 235 minor.
      final rule = _rule('k', amount: 1, currency: 'KWD', start: '2027-01-05');
      final s = AnnualCostCalculator.compute(
        rules: [rule],
        today: today,
        baseCurrency: 'DOP',
        latestRatesToBase: const {'KWD': 19550000000},
      );
      expect(s.items.single.annualMinor, 12);
      expect(s.items.single.annualBaseMinor, 235);
      expect(s.totalBaseMinor, 235);
    });

    test('half-even tie rounds to even', () {
      // 5 x 12 = 60 minor KWD = 0.06 KWD x 0.75 = 0.045 DOP = 4.5 minor -> 4.
      final rule = _rule('k', amount: 5, currency: 'KWD', start: '2027-01-05');
      final s = AnnualCostCalculator.compute(
        rules: [rule],
        today: today,
        baseCurrency: 'DOP',
        latestRatesToBase: const {'KWD': 75000000},
      );
      expect(s.items.single.annualBaseMinor, 4);
    });

    test('rule without rate: withoutRateCount 1 and excluded from total', () {
      final a = _rule('a', amount: 1000, start: '2027-01-05');
      final b = _rule('b', amount: 10, currency: 'USD', start: '2027-01-05');
      final s = AnnualCostCalculator.compute(
        rules: [a, b],
        today: today,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(s.withoutRateCount, 1);
      expect(s.totalBaseMinor, 12000);
      expect(s.items.firstWhere((i) => i.rule.id == 'b').annualBaseMinor, isNull);
      expect(s.items.firstWhere((i) => i.rule.id == 'b').annualMinor, 120);
    });

    test('only active expense rules', () {
      final s = AnnualCostCalculator.compute(
        rules: [
          _rule('inc', kind: TransactionKind.income),
          _rule('tr', kind: TransactionKind.transfer, toAccountId: 'x'),
          _rule('p', status: RecurringStatus.paused),
        ],
        today: today,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(s.items, isEmpty);
      expect(s.totalBaseMinor, 0);
    });
  });

  group('PriceChangeDetector', () {
    test('changeBp(1000, 1120) == 1200', () {
      expect(PriceChangeDetector.changeBp(ruleAmountMinor: 1000, lastPostedMinor: 1120), 1200);
    });
    test('equal -> null', () {
      expect(PriceChangeDetector.changeBp(ruleAmountMinor: 1000, lastPostedMinor: 1000), isNull);
    });
    test('decrease is negative and rounds half-even', () {
      expect(PriceChangeDetector.changeBp(ruleAmountMinor: 1000, lastPostedMinor: 900), -1000);
      // (1 * 10000) / 3 = 3333.33 -> 3333
      expect(PriceChangeDetector.changeBp(ruleAmountMinor: 3, lastPostedMinor: 4), 3333);
      // 10000 * 1 / 16 = 625 exactly; 10000/32 = 312.5 -> 312
      expect(PriceChangeDetector.changeBp(ruleAmountMinor: 32, lastPostedMinor: 33), 312);
    });
  });

  group('UpcomingAggregator', () {
    test('outflows exclude transfers and income; byDay sums in base', () {
      final rules = [
        _rule('e', amount: 1000, start: '2027-01-05', categoryId: 'c1'),
        _rule('u', amount: 10, currency: 'USD', start: '2027-01-05', categoryId: 'c2'),
        _rule('t', kind: TransactionKind.transfer, toAccountId: 'x', start: '2027-01-05'),
        _rule('i', kind: TransactionKind.income, start: '2027-01-05'),
      ];
      final r = UpcomingAggregator.outflowsByDay(
        rules: rules,
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {'USD': 6000000000},
      );
      expect(r.byDay, {'2027-01-05': 1000 + 600});
      expect(r.totalBaseMinor, 1600);
      expect(r.withoutRateCount, 0);
    });

    test('items without rate counted apart', () {
      final r = UpcomingAggregator.outflowsByDay(
        rules: [_rule('u', currency: 'USD', start: '2027-01-05')],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(r.byDay, isEmpty);
      expect(r.totalBaseMinor, 0);
      expect(r.withoutRateCount, 1);
    });

    test('byCategory groups expenses', () {
      final r = UpcomingAggregator.byCategory(
        rules: [
          _rule('a', amount: 1000, start: '2027-01-05', categoryId: 'c1'),
          _rule('b', amount: 500, start: '2027-01-06', categoryId: 'c1'),
          _rule('c', amount: 700, start: '2027-01-07'),
          _rule('t', kind: TransactionKind.transfer, toAccountId: 'x', start: '2027-01-05'),
        ],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(r.byCategory, {'c1': 1500, null: 700});
      expect(r.withoutRateCount, 0);
    });
  });

  group('scheduled movements (loan installments)', () {
    // Payable installment due 2027-01-10: 8000 principal + 2000 interest/fee.
    const principal = ScheduledMovement(
      date: '2027-01-10',
      kind: TransactionKind.transfer,
      accountId: 'a1',
      amountMinor: 8000,
      currencyCode: 'DOP',
      toAccountId: 'loan',
      toAmountMinor: 8000,
      label: 'Banco',
      loanId: 'l1',
      countsAsOutflow: true,
    );
    const interest = ScheduledMovement(
      date: '2027-01-10',
      kind: TransactionKind.expense,
      accountId: 'a1',
      amountMinor: 2000,
      currencyCode: 'DOP',
      categoryId: 'cInt',
      label: 'Banco',
      loanId: 'l1',
    );

    test('projection: payment account loses the total, loan account gains principal', () {
      final r = ProjectionCalculator.project(
        accounts: {
          'a1': _acc(50000),
          'loan': _acc(-100000, type: AccountType.loanPayable),
        },
        rules: const [],
        pending: const [],
        futureDated: const [],
        extra: const [principal, interest],
        today: today,
        days: 30,
      );
      expect(_on(r['a1']!, '2027-01-09'), 50000);
      expect(_on(r['a1']!, '2027-01-10'), 40000);
      expect(_on(r['loan']!, '2027-01-10'), -92000);
    });

    test('projection: overdue movement lands today', () {
      final r = ProjectionCalculator.project(
        accounts: {'a1': _acc(50000)},
        rules: const [],
        pending: const [],
        futureDated: const [],
        extra: const [
          ScheduledMovement(
            date: '2026-12-01',
            kind: TransactionKind.expense,
            accountId: 'a1',
            amountMinor: 2000,
            currencyCode: 'DOP',
            label: 'x',
          ),
        ],
        today: today,
        days: 30,
      );
      expect(_on(r['a1']!, '2027-01-01'), 48000);
    });

    test('category bars count only interest and fee, never the principal transfer', () {
      final r = UpcomingAggregator.byCategory(
        rules: const [],
        extra: const [principal, interest],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(r.byCategory, {'cInt': 2000});
      expect(r.totalBaseMinor, 2000);
    });

    test('heat map counts the whole installment of a payable loan', () {
      final r = UpcomingAggregator.outflowsByDay(
        rules: const [],
        extra: const [principal, interest],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(r.byDay, {'2027-01-10': 10000});
      expect(r.withoutRateCount, 0);
    });

    test('heat map ignores receivable installments and out-of-window dates', () {
      final r = UpcomingAggregator.outflowsByDay(
        rules: const [],
        extra: const [
          ScheduledMovement(
            date: '2027-01-10',
            kind: TransactionKind.income,
            accountId: 'a1',
            amountMinor: 2000,
            currencyCode: 'DOP',
            label: 'x',
          ),
          ScheduledMovement(
            date: '2027-06-10',
            kind: TransactionKind.expense,
            accountId: 'a1',
            amountMinor: 2000,
            currencyCode: 'DOP',
            label: 'y',
          ),
        ],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(r.byDay, isEmpty);
    });

    test('foreign-currency movement converts to base; no rate counts once', () {
      const usd = ScheduledMovement(
        date: '2027-01-10',
        kind: TransactionKind.transfer,
        accountId: 'a1',
        amountMinor: 1000,
        currencyCode: 'USD',
        toAccountId: 'loan',
        toAmountMinor: 1000,
        label: 'Banco',
        loanId: 'l1',
        countsAsOutflow: true,
      );
      final ok = UpcomingAggregator.outflowsByDay(
        rules: const [],
        extra: const [usd],
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {'USD': 6000000000},
      );
      expect(ok.byDay, {'2027-01-10': 60000});
      final missing = UpcomingAggregator.outflowsByDay(
        rules: const [],
        extra: const [usd],
        extraWithoutRate: 1,
        today: today,
        days: 30,
        baseCurrency: 'DOP',
        latestRatesToBase: const {},
      );
      expect(missing.byDay, isEmpty);
      expect(missing.withoutRateCount, 2);
    });
  });
}
