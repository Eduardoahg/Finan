import 'package:finan_app/features/recurring/domain/occurrence_prefill.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

const _rule = RecurringRule(
  id: 'r',
  name: 'Renta',
  kind: TransactionKind.expense,
  accountId: 'a',
  amountMinor: 1000,
  currencyCode: 'DOP',
  schedule: RecurringSchedule(frequency: RecurrenceFrequency.monthly, startOn: '2026-01-05'),
  occurrenceCount: 0,
  mode: RecurringMode.ask,
  status: RecurringStatus.active,
);

void main() {
  final time = DateTime(2026, 12, 10, 14, 30);

  test('fecha valida: borrador en esa fecha con la hora dada', () {
    final d = occurrencePrefill(_rule, '2026-02-05', time)!;
    expect(d.occurredAt, DateTime(2026, 2, 5, 14, 30));
    expect(d.recurringDueOn, '2026-02-05');
    expect(d.origin, TransactionOrigin.recurring);
  });

  test('fecha mal formada o inexistente: null', () {
    for (final bad in ['x', '2026-2-5', '2026-02-30', '2026-13-01', '']) {
      expect(occurrencePrefill(_rule, bad, time), isNull, reason: bad);
    }
  });
}
