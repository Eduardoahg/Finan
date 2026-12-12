import 'package:finan_app/core/notifications/fnv1a.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/goals/domain/goal_pace.dart';
import 'package:finan_app/features/savings/domain/savings_notice_builder.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

class _Texts implements SavingsNoticeTexts {
  @override
  String goalBehindTitle() => 'BEHIND';
  @override
  String goalBehindBody(String goalName) => goalName;
  @override
  String certificateSoonTitle() => 'SOON';
  @override
  String certificateTodayTitle() => 'TODAY';
  @override
  String certificateBody(String accountName, String date) => '$accountName|$date';
}

Goal _goal(
  String id, {
  int progress = 0,
  String name = 'Viaje 2027',
  String deadline = '2027-06-30',
}) => Goal(
  id: id,
  name: name,
  targetMinor: 987654321,
  currencyCode: 'DOP',
  accountId: 'a',
  startOn: '2026-01-01',
  deadline: deadline,
  status: GoalStatus.active,
  colorToken: 'slate',
  progressMinor: progress,
);

(Account, SavingsProfile) _cert(
  String id, {
  String maturityOn = '2026-12-20',
  bool autoRenew = false,
}) => (
  Account(
    id: id,
    name: 'CD Popular',
    type: AccountType.savings,
    currencyCode: 'DOP',
    openingBalanceMinor: 987654321,
    openingDate: DateTime(2026),
  ),
  SavingsProfile(
    id: 'p-$id',
    accountId: id,
    institution: SavingsInstitution.bank,
    kind: SavingsKind.certificate,
    compounding: Compounding.atMaturity,
    startOn: '2026-06-20',
    termMonths: 6,
    maturityOn: maturityOn,
    autoRenew: autoRenew,
  ),
);

final _now = DateTime(2026, 12, 10, 8);

void main() {
  test('behind goal: one notice on day 1 of next month at 09:00', () {
    final notices = SavingsNoticeBuilder.build(
      goals: [_goal('g1')],
      certificates: const [],
      now: _now,
      texts: _Texts(),
    );
    expect(notices, hasLength(1));
    expect(notices.single.at, DateTime(2027, 1, 1, 9));
    expect(notices.single.title, 'BEHIND');
    expect(notices.single.body, 'Viaje 2027');
    expect(notices.single.id, noticeIdOf('savings|goal|g1|2027-01-01'));
  });

  test('a goal on pace today but behind by day 1 of next month gets the notice', () {
    final onPaceToday = GoalPace.expectedByToday(_goal('g1'), '2026-12-10')!;
    final g = _goal('g1', progress: onPaceToday);
    expect(GoalPace.isBehind(g, '2026-12-10'), isFalse);
    expect(GoalPace.isBehind(g, '2027-01-01'), isTrue);
    final notices = SavingsNoticeBuilder.build(
      goals: [g],
      certificates: const [],
      now: _now,
      texts: _Texts(),
    );
    expect(notices.single.at, DateTime(2027, 1, 1, 9));
  });

  test('a goal due this month gets no notice next month (past deadline then)', () {
    final notices = SavingsNoticeBuilder.build(
      goals: [_goal('g1', deadline: '2026-12-31')],
      certificates: const [],
      now: _now,
      texts: _Texts(),
    );
    expect(notices, isEmpty);

    final onDayOne = SavingsNoticeBuilder.build(
      goals: [_goal('g1', deadline: '2027-01-01')],
      certificates: const [],
      now: _now,
      texts: _Texts(),
    );
    expect(onDayOne.map((n) => n.at), [DateTime(2027, 1, 1, 9)]);
  });

  test('a goal back on pace no longer brings a notice', () {
    final notices = SavingsNoticeBuilder.build(
      goals: [_goal('g1', progress: 987654321)],
      certificates: const [],
      now: _now,
      texts: _Texts(),
    );
    expect(notices, isEmpty);
  });

  test('certificate: 5 days before and on the maturity day, 09:00', () {
    final notices = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1')],
      now: _now,
      texts: _Texts(),
    );
    expect(notices.map((n) => n.at), [DateTime(2026, 12, 15, 9), DateTime(2026, 12, 20, 9)]);
    expect(notices.map((n) => n.title), ['SOON', 'TODAY']);
    expect(notices.first.body, startsWith('CD Popular|'));
    expect(notices.first.id, noticeIdOf('savings|cert|c1|2026-12-20|soon'));
    expect(notices.last.id, noticeIdOf('savings|cert|c1|2026-12-20|today'));
  });

  test('only future instants; a matured certificate without renewal has none', () {
    final soonPast = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-12')],
      now: _now,
      texts: _Texts(),
    );
    expect(soonPast.map((n) => n.at), [DateTime(2026, 12, 12, 9)]);

    final matured = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-01')],
      now: _now,
      texts: _Texts(),
    );
    expect(matured, isEmpty);
  });

  test('auto-renew: notices of the next terms', () {
    final notices = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-06-12', autoRenew: true)],
      now: _now,
      texts: _Texts(),
    );
    // 2026-12-12 (today notice only: soon was 12-07) and 2027-06-12.
    expect(notices.map((n) => n.at), [
      DateTime(2026, 12, 12, 9),
      DateTime(2027, 6, 7, 9),
      DateTime(2027, 6, 12, 9),
    ]);
  });

  test('auto-renew on maturity day has renewed: no notice for that day', () {
    final notices = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-10', autoRenew: true)],
      now: _now,
      texts: _Texts(),
    );
    expect(notices.map((n) => n.at), [
      DateTime(2027, 6, 5, 9),
      DateTime(2027, 6, 10, 9),
      DateTime(2027, 12, 5, 9),
      DateTime(2027, 12, 10, 9),
    ]);
  });

  test('non-renewing certificate keeps its maturity-day notice before 09:00', () {
    final notices = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-10')],
      now: _now,
      texts: _Texts(),
    );
    expect(notices.map((n) => (n.at, n.title)), [(DateTime(2026, 12, 10, 9), 'TODAY')]);
  });

  test('no text carries amount digits; ids are stable', () {
    List<String> texts() => [
      for (final n in SavingsNoticeBuilder.build(
        goals: [_goal('g1')],
        certificates: [_cert('c1')],
        now: _now,
        texts: _Texts(),
      ))
        '${n.title} ${n.body}',
    ];
    for (final t in texts()) {
      expect(t.contains('987654321'), isFalse);
      expect(t.contains('9876543.21'), isFalse);
      expect(t.contains('9,876,543.21'), isFalse);
    }
    final a = SavingsNoticeBuilder.build(
      goals: [_goal('g1')],
      certificates: [_cert('c1')],
      now: _now,
      texts: _Texts(),
    );
    final b = SavingsNoticeBuilder.build(
      goals: [_goal('g1')],
      certificates: [_cert('c1')],
      now: _now.add(const Duration(minutes: 5)),
      texts: _Texts(),
    );
    expect(a.map((n) => n.id), b.map((n) => n.id));
  });

  test('malformed maturity dates are skipped', () {
    final notices = SavingsNoticeBuilder.build(
      goals: const [],
      certificates: [
        _cert('c1', maturityOn: 'bad'),
        _cert('c2', maturityOn: 'bad', autoRenew: true),
      ],
      now: _now,
      texts: _Texts(),
    );
    expect(notices, isEmpty);
  });

  test('savings notice source name', () {
    expect(savingsNoticeSource, 'savings');
  });
}
