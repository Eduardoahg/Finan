import 'package:finan_app/core/money/money.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule_validator.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/domain/transaction_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final accounts = <String, AccountFacts>{
    'a': (currencyCode: 'DOP', isArchived: false),
    'b': (currencyCode: 'DOP', isArchived: false),
    'usd': (currencyCode: 'USD', isArchived: false),
    'old': (currencyCode: 'DOP', isArchived: true),
  };

  RecurringRuleDraft draft({
    String name = 'Renta',
    TransactionKind kind = TransactionKind.expense,
    String accountId = 'a',
    String? toAccountId,
    int amountMinor = 1000,
    int? toAmountMinor,
    RecurringSchedule? schedule,
  }) => RecurringRuleDraft(
    name: name,
    kind: kind,
    accountId: accountId,
    toAccountId: toAccountId,
    amountMinor: amountMinor,
    toAmountMinor: toAmountMinor,
    schedule:
        schedule ??
        const RecurringSchedule(
          frequency: RecurrenceFrequency.monthly,
          startOn: '2026-01-01',
        ),
    mode: RecurringMode.ask,
  );

  Map<String, String> run(RecurringRuleDraft d) =>
      RecurringRuleValidator.validate(d, accounts: accounts);

  RecurringSchedule sched({
    RecurrenceFrequency f = RecurrenceFrequency.monthly,
    int interval = 1,
    int? day,
    String? endOn,
    int? max,
  }) => RecurringSchedule(
    frequency: f,
    interval: interval,
    byMonthDay: day,
    startOn: '2026-03-10',
    endOn: endOn,
    maxOccurrences: max,
  );

  test('valid draft has no errors', () => expect(run(draft()), isEmpty));

  test('rechaza adjustment', () {
    expect(run(draft(kind: TransactionKind.adjustment)), contains('kind'));
  });

  test('transfer sin destino -> toAccount', () {
    expect(run(draft(kind: TransactionKind.transfer)), contains('toAccount'));
  });

  test('transfer misma cuenta -> toAccount', () {
    final e = run(draft(kind: TransactionKind.transfer, toAccountId: 'a'));
    expect(e, contains('toAccount'));
  });

  test('transfer entre monedas sin toAmount no es error', () {
    final e = run(draft(kind: TransactionKind.transfer, toAccountId: 'usd'));
    expect(e, isEmpty);
  });

  test('toAmount no positivo -> toAmount', () {
    final e = run(
      draft(kind: TransactionKind.transfer, toAccountId: 'usd', toAmountMinor: 0),
    );
    expect(e, contains('toAmount'));
  });

  test('transfer con categoria -> category', () {
    final d = draft(kind: TransactionKind.transfer, toAccountId: 'b').copyWith(categoryId: 'c');
    expect(run(d), contains('category'));
    expect(run(draft().copyWith(categoryId: 'c')), isNot(contains('category')));
  });

  test('destino en gasto -> toAccount', () {
    expect(run(draft(toAccountId: 'b')), contains('toAccount'));
  });

  test('byMonthDay 0 -> error, -1 ok, 32 -> error', () {
    expect(run(draft(schedule: sched(day: 0))), contains('byMonthDay'));
    expect(run(draft(schedule: sched(day: -1))), isEmpty);
    expect(run(draft(schedule: sched(day: 32))), contains('byMonthDay'));
    expect(run(draft(schedule: sched(day: 31))), isEmpty);
  });

  test('byMonthDay con weekly -> byMonthDay', () {
    final e = run(draft(schedule: sched(f: RecurrenceFrequency.weekly, day: 5)));
    expect(e, contains('byMonthDay'));
  });

  test('endOn < startOn -> endOn', () {
    expect(run(draft(schedule: sched(endOn: '2026-03-09'))), contains('endOn'));
    expect(run(draft(schedule: sched(endOn: '2026-03-10'))), isEmpty);
  });

  test('interval 0 -> interval', () {
    expect(run(draft(schedule: sched(interval: 0))), contains('interval'));
  });

  test('maxOccurrences 0 -> maxOccurrences', () {
    expect(run(draft(schedule: sched(max: 0))), contains('maxOccurrences'));
  });

  test('nombre vacio o > 80 -> name', () {
    expect(run(draft(name: '  ')), contains('name'));
    expect(run(draft(name: 'x' * 81)), contains('name'));
    expect(run(draft(name: 'x' * 80)), isEmpty);
  });

  test('cuenta archivada o inexistente -> account', () {
    expect(run(draft(accountId: 'old')), contains('account'));
    expect(run(draft(accountId: 'zzz')), contains('account'));
  });

  test('monto <= 0 -> amount', () {
    expect(run(draft(amountMinor: 0)), contains('amount'));
  });

  test('yearly con byMonthDay es valido; daily y weekly no', () {
    expect(
      run(draft(schedule: sched(f: RecurrenceFrequency.yearly, day: 15))),
      isEmpty,
    );
    expect(
      run(draft(schedule: sched(f: RecurrenceFrequency.daily, day: 15))),
      contains('byMonthDay'),
    );
    expect(
      run(draft(schedule: sched(f: RecurrenceFrequency.weekly, day: 15))),
      contains('byMonthDay'),
    );
  });

  test('interval 1 y 999 validos, 1000 invalido', () {
    expect(run(draft(schedule: sched(interval: 1))), isEmpty);
    expect(run(draft(schedule: sched(interval: 999))), isEmpty);
    expect(run(draft(schedule: sched(interval: 1000))), contains('interval'));
  });

  test('destino archivado -> toAccount', () {
    final e = run(draft(kind: TransactionKind.transfer, toAccountId: 'old'));
    expect(e, contains('toAccount'));
  });

  test('monto sobre kMaxAbsMinor -> amount', () {
    expect(run(draft(amountMinor: kMaxAbsMinor + 1)), contains('amount'));
    expect(run(draft(amountMinor: kMaxAbsMinor)), isEmpty);
  });
}
