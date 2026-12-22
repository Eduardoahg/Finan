import 'package:finan_app/features/insights/domain/insight.dart';
import 'package:finan_app/features/insights/domain/insights_engine.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseFact fact(
  String on,
  int minor, {
  String? cat = 'food',
  String? who,
  String text = '',
  bool fromRule = false,
}) => ExpenseFact(
  occurredOn: on,
  baseMinor: minor,
  categoryId: cat,
  counterpartyId: who,
  description: text,
  fromRule: fromRule,
);

final today = DateTime(2026, 12, 20);

List<Insight> run(List<ExpenseFact> facts, {DateTime? on}) =>
    InsightsEngine.compute(facts, today: on ?? today);

void main() {
  test('no expenses, nothing to say', () => expect(run([]), isEmpty));

  group('large expense', () {
    final usual = [
      for (final d in [
        '2026-10-02',
        '2026-10-09',
        '2026-10-16',
        '2026-11-02',
        '2026-11-09',
        '2026-11-16',
      ])
        fact(d, 1000),
    ];

    test('a recent expense five times the usual is reported', () {
      final got = run([...usual, fact('2026-12-18', 5000)]).whereType<LargeExpense>().single;
      expect(got.baseMinor, 5000);
      expect(got.occurredOn, '2026-12-18');
      expect(got.categoryId, 'food');
      expect(got.timesTypical, 5);
    });

    test('needs at least five earlier expenses in the category', () {
      expect(run([...usual.take(4), fact('2026-12-18', 5000)]).whereType<LargeExpense>(), isEmpty);
    });

    test('only looks at the last seven days', () {
      expect(run([...usual, fact('2026-12-10', 5000)]).whereType<LargeExpense>(), isEmpty);
    });

    test('below three times the usual is normal', () {
      expect(run([...usual, fact('2026-12-18', 2999)]).whereType<LargeExpense>(), isEmpty);
    });
  });

  group('category spike', () {
    final past = [fact('2026-09-05', 1000), fact('2026-10-05', 1000), fact('2026-11-05', 1000)];

    test('twice the average up to the same day is reported', () {
      final got = run([...past, fact('2026-12-05', 2000)]).whereType<CategorySpike>().single;
      expect(got.categoryId, 'food');
      expect(got.currentMinor, 2000);
      expect(got.averageMinor, 1000);
      expect(got.increaseBp, 10000);
    });

    test('expenses after today\'s day in past months do not count', () {
      final got = run([...past, fact('2026-11-25', 9000), fact('2026-12-05', 2000)])
          .whereType<CategorySpike>()
          .single;
      expect(got.averageMinor, 1000);
    });

    test('less than 25 % more is not a spike', () {
      expect(run([...past, fact('2026-12-05', 1240)]).whereType<CategorySpike>(), isEmpty);
    });

    test('nothing in the first days of the month', () {
      expect(
        run([
          ...past,
          fact('2026-12-02', 5000),
        ], on: DateTime(2026, 12, 3)).whereType<CategorySpike>(),
        isEmpty,
      );
    });

    test('needs data in at least two of the three earlier months', () {
      expect(
        run([fact('2026-11-05', 1000), fact('2026-12-05', 5000)]).whereType<CategorySpike>(),
        isEmpty,
      );
    });
  });

  group('possible subscription', () {
    test('same counterparty, same amount, three months in a row', () {
      final got = run([
        fact('2026-09-03', 500, who: 'cp-1', text: 'Streaming'),
        fact('2026-10-03', 500, who: 'cp-1', text: 'Streaming'),
        fact('2026-11-03', 510, who: 'cp-1', text: 'Streaming'),
      ]).whereType<PossibleSubscription>().single;
      expect(got.counterpartyId, 'cp-1');
      expect(got.typicalMinor, 500);
      expect(got.months, 3);
    });

    test('grouped by description when there is no counterparty', () {
      final got = run([
        fact('2026-09-03', 300, text: 'Música '),
        fact('2026-10-03', 300, text: 'música'),
        fact('2026-11-03', 300, text: 'MÚSICA'),
        fact('2026-12-03', 300, text: 'Música'),
      ]).whereType<PossibleSubscription>().single;
      expect(got.counterpartyId, isNull);
      expect(got.description, 'Música');
      expect(got.months, 4);
    });

    test('already posted by a recurring rule is not reported', () {
      expect(
        run([
          fact('2026-09-03', 500, who: 'cp-1'),
          fact('2026-10-03', 500, who: 'cp-1', fromRule: true),
          fact('2026-11-03', 500, who: 'cp-1'),
        ]).whereType<PossibleSubscription>(),
        isEmpty,
      );
    });

    test('amounts that vary more than 10 % are not a subscription', () {
      expect(
        run([
          fact('2026-09-03', 500, who: 'cp-1'),
          fact('2026-10-03', 700, who: 'cp-1'),
          fact('2026-11-03', 500, who: 'cp-1'),
        ]).whereType<PossibleSubscription>(),
        isEmpty,
      );
    });

    test('a shop visited several times a month is not a subscription', () {
      expect(
        run([
          for (final m in ['09', '10', '11']) ...[
            fact('2026-$m-03', 500, who: 'cp-1'),
            fact('2026-$m-17', 500, who: 'cp-1'),
          ],
        ]).whereType<PossibleSubscription>(),
        isEmpty,
      );
    });

    test('a missing month breaks it', () {
      expect(
        run([
          fact('2026-09-03', 500, who: 'cp-1'),
          fact('2026-11-03', 500, who: 'cp-1'),
          fact('2026-12-03', 500, who: 'cp-1'),
        ]).whereType<PossibleSubscription>(),
        isEmpty,
      );
    });
  });

  group('small frequent', () {
    test('twelve small expenses in one category that add up', () {
      final got = run([
        fact('2026-12-01', 5000, cat: 'rent'),
        for (var d = 1; d <= 12; d++)
          fact('2026-12-${d.toString().padLeft(2, '0')}', 100, cat: 'cafe'),
      ]).whereType<SmallFrequent>().single;
      expect(got.categoryId, 'cafe');
      expect(got.count, 12);
      expect(got.totalMinor, 1200);
    });

    test('fewer than ten is not reported', () {
      expect(
        run([
          fact('2026-12-01', 5000, cat: 'rent'),
          for (var d = 1; d <= 9; d++) fact('2026-12-0$d', 100, cat: 'cafe'),
        ]).whereType<SmallFrequent>(),
        isEmpty,
      );
    });
  });

  test('at most three, most important first', () {
    final got = run([
      for (final d in [
        '2026-10-02',
        '2026-10-09',
        '2026-10-16',
        '2026-11-02',
        '2026-11-09',
        '2026-11-16',
      ])
        fact(d, 1000),
      fact('2026-12-18', 5000),
      fact('2026-09-05', 900, cat: 'fun'),
      fact('2026-10-05', 900, cat: 'fun'),
      fact('2026-11-05', 900, cat: 'fun'),
      fact('2026-12-05', 3000, cat: 'fun'),
      fact('2026-09-03', 500, cat: 'subs', who: 'cp-1'),
      fact('2026-10-03', 500, cat: 'subs', who: 'cp-1'),
      fact('2026-11-03', 500, cat: 'subs', who: 'cp-1'),
      for (var d = 1; d <= 12; d++)
        fact('2026-12-${d.toString().padLeft(2, '0')}', 10, cat: 'cafe'),
    ]);
    expect(got, hasLength(3));
    expect(got[0], isA<LargeExpense>());
    expect(got[1], isA<CategorySpike>());
    expect(got[2], isA<PossibleSubscription>());
  });
}
