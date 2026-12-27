import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/money/money_formatter.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/features/recurring/domain/notice_builder.dart';
import 'package:finan_app/features/recurring/domain/notice_policy.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

class _Texts implements NoticeTexts {
  @override
  String dueTitle() => 'DUE';
  @override
  String dueBody(String name, String date, {required bool automatic}) =>
      '$name|$date|${automatic ? 'auto' : 'ask'}';
  @override
  String title() => 'T';
  @override
  String lastChanceTitle() => 'LAST';
  @override
  String body(String name, String date, String reason) => '$name|$date|$reason';
  @override
  String lastChanceBody(String name, String date, String reason, String amount) =>
      '$name|$date|$reason|$amount';
  @override
  String reason(PendingReason reason, {required String from, required String to}) =>
      '${reason.name}:$from>$to';
}

const _rule = RecurringRule(
  id: 'rule-1',
  name: 'Netflix',
  kind: TransactionKind.expense,
  accountId: 'a',
  amountMinor: 123456,
  currencyCode: 'USD',
  schedule: RecurringSchedule(frequency: RecurrenceFrequency.monthly, startOn: '2026-12-01'),
  occurrenceCount: 0,
  mode: RecurringMode.ask,
  status: RecurringStatus.active,
);

const _item = PendingOccurrence(
  ruleId: 'rule-1',
  dueOn: '2026-12-01',
  enteredOn: '2026-12-10',
  reason: PendingReason.missingRate,
  noticesSent: 0,
);

List<ScheduledNotice> _build({bool privacy = false, DateTime? now}) => NoticeBuilder.build(
  [(_item, _rule)],
  now: now ?? DateTime(2026, 12, 10, 8),
  privacyMode: privacy,
  texts: _Texts(),
  formatter: const MoneyFormatter(),
  baseCurrency: 'DOP',
);

void main() {
  test('4 avisos con ids distintos y estables', () {
    final a = _build();
    final b = _build();
    expect(a, hasLength(4));
    expect({for (final n in a) n.id}, hasLength(4));
    expect([for (final n in a) n.id], [for (final n in b) n.id]);
    expect(a.every((n) => n.id >= 0 && n.id <= 0x7fffffff), isTrue);
    expect(a.first.id, NoticeBuilder.noticeId('rule-1', '2026-12-01', NoticeStage.first));
    expect(a.first.at, DateTime(2026, 12, 25, 9));
  });

  test('aviso normal sin monto', () {
    final n = _build().first;
    expect(n.title, 'T');
    expect(n.body, 'Netflix|1 dic 2026|missingRate:USD>DOP');
    expect(n.body.contains('1,234'), isFalse);
  });

  test('lastChance con monto formateado', () {
    final n = _build().last;
    expect(n.title, 'LAST');
    expect(n.body, endsWith('|${const MoneyFormatter().formatMinor(123456, Currency.usd)}'));
    expect(n.body, contains('1,234.56'));
  });

  test('lastChance sin monto si privacyMode', () {
    final n = _build(privacy: true).last;
    expect(n.title, 'LAST');
    expect(n.body, 'Netflix|1 dic 2026|missingRate:USD>DOP');
  });

  test('solo avisos futuros', () {
    expect(_build(now: DateTime(2026, 12, 26)), hasLength(3));
    expect(_build(now: DateTime(2027, 2)), isEmpty);
  });

  test('solo el item abierto más antiguo de cada regla recibe avisos', () {
    const later = PendingOccurrence(
      ruleId: 'rule-1',
      dueOn: '2027-01-01',
      enteredOn: '2026-12-10',
      reason: PendingReason.missingRate,
      noticesSent: 0,
    );
    final list = NoticeBuilder.build(
      [(later, _rule), (_item, _rule)],
      now: DateTime(2026, 12, 10, 8),
      privacyMode: false,
      texts: _Texts(),
      formatter: const MoneyFormatter(),
      baseCurrency: 'DOP',
    );
    expect(list, hasLength(4));
    expect(list.first.id, NoticeBuilder.noticeId('rule-1', '2026-12-01', NoticeStage.first));
  });

  test('como máximo maxScheduled avisos, los más próximos', () {
    final items = [
      for (var i = 0; i < 30; i++)
        (
          PendingOccurrence(
            ruleId: 'r$i',
            dueOn: '2026-12-01',
            enteredOn: LocalDates.format(DateTime(2026, 12, 10 + i)),
            reason: PendingReason.missingRate,
            noticesSent: 0,
          ),
          _rule.copyWith(id: 'r$i'),
        ),
    ];
    final list = NoticeBuilder.build(
      items,
      now: DateTime(2026, 12, 10, 8),
      privacyMode: false,
      texts: _Texts(),
      formatter: const MoneyFormatter(),
      baseCurrency: 'DOP',
    );
    expect(list, hasLength(NoticeBuilder.maxScheduled));
    for (var i = 1; i < list.length; i++) {
      expect(list[i].at.isBefore(list[i - 1].at), isFalse);
    }
    expect(list.first.id, NoticeBuilder.noticeId('r0', '2026-12-01', NoticeStage.first));
  });
}
