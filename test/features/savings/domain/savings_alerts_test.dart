import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/loans/domain/loan_due_alerts.dart';
import 'package:finan_app/features/savings/domain/savings_alerts.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

Goal _goal(
  String id, {
  String name = 'Viaje',
  int target = 120000,
  int progress = 0,
  String startOn = '2026-01-01',
  String? deadline = '2026-12-31',
  GoalStatus status = GoalStatus.active,
}) => Goal(
  id: id,
  name: name,
  targetMinor: target,
  currencyCode: 'DOP',
  accountId: 'a',
  startOn: startOn,
  deadline: deadline,
  status: status,
  colorToken: 'slate',
  progressMinor: progress,
);

(Account, SavingsProfile) _cert(
  String id, {
  String name = 'Certificado',
  String maturityOn = '2026-12-15',
  int termMonths = 6,
  bool autoRenew = false,
  SavingsKind kind = SavingsKind.certificate,
  bool archived = false,
}) => (
  Account(
    id: id,
    name: name,
    type: AccountType.savings,
    currencyCode: 'DOP',
    openingBalanceMinor: 0,
    openingDate: DateTime(2026),
    isArchived: archived,
  ),
  SavingsProfile(
    id: 'p-$id',
    accountId: id,
    institution: SavingsInstitution.bank,
    kind: kind,
    compounding: kind == SavingsKind.certificate ? Compounding.atMaturity : Compounding.monthly,
    startOn: kind == SavingsKind.certificate ? '2026-06-15' : null,
    termMonths: kind == SavingsKind.certificate ? termMonths : null,
    maturityOn: kind == SavingsKind.certificate ? maturityOn : null,
    autoRenew: kind == SavingsKind.certificate ? autoRenew : null,
  ),
);

const _today = '2026-12-10';

void main() {
  test('goal below its pace is behind', () {
    final alerts = SavingsAlerts.select(
      goals: [_goal('g1')],
      certificates: const [],
      today: _today,
    );
    expect(alerts, hasLength(1));
    expect(alerts.single, isA<GoalBehindAlert>());
    expect((alerts.single as GoalBehindAlert).goal.id, 'g1');
  });

  test('goal on pace, achieved or archived does not alert', () {
    final alerts = SavingsAlerts.select(
      goals: [
        _goal('ok', progress: 120000),
        _goal('done', status: GoalStatus.achieved),
        _goal('arch', status: GoalStatus.archived),
        _goal('free', deadline: null),
      ],
      certificates: const [],
      today: _today,
    );
    expect(alerts, isEmpty);
  });

  test('deadline passed without reaching it is past deadline, never also behind', () {
    final alerts = SavingsAlerts.select(
      goals: [_goal('g1', deadline: '2026-12-01')],
      certificates: const [],
      today: _today,
    );
    expect(alerts, hasLength(1));
    expect(alerts.single, isA<GoalPastDeadlineAlert>());
  });

  test('certificate maturing in 5 days alerts with days 5; in 6 days does not', () {
    final five = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', name: 'CD Popular', maturityOn: '2026-12-15')],
      today: _today,
    );
    expect(LoanDueAlerts.alertDays, 5);
    expect(five, hasLength(1));
    final alert = five.single as CertificateDueAlert;
    expect(alert.accountId, 'c1');
    expect(alert.accountName, 'CD Popular');
    expect(alert.days, 5);

    final six = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-16')],
      today: _today,
    );
    expect(six, isEmpty);
  });

  test('certificate maturing today alerts with days 0; a matured one does not', () {
    final today = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: _today)],
      today: _today,
    );
    expect((today.single as CertificateDueAlert).days, 0);

    final past = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-12-01')],
      today: _today,
    );
    expect(past, isEmpty);
  });

  test('auto-renew certificate already matured uses the next term', () {
    // 2026-06-12 + 6 months = 2026-12-12: 2 days away.
    final alerts = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: '2026-06-12', autoRenew: true)],
      today: _today,
    );
    expect((alerts.single as CertificateDueAlert).days, 2);
  });

  test('auto-renew certificate on its maturity day is already in the next term', () {
    final alerts = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: _today, autoRenew: true)],
      today: _today,
    );
    expect(alerts, isEmpty);
  });

  test('non-certificate profiles and archived accounts are ignored', () {
    final alerts = SavingsAlerts.select(
      goals: const [],
      certificates: [
        _cert('d', kind: SavingsKind.demand),
        _cert('c', archived: true),
      ],
      today: _today,
    );
    expect(alerts, isEmpty);
  });

  test('order: past deadline, certificates by days, behind; at most 3', () {
    final alerts = SavingsAlerts.select(
      goals: [
        _goal('behind'),
        _goal('past', deadline: '2026-12-05'),
      ],
      certificates: [
        _cert('c5', maturityOn: '2026-12-15'),
        _cert('c1', maturityOn: '2026-12-11'),
      ],
      today: _today,
    );
    expect(alerts, hasLength(3));
    expect(alerts[0], isA<GoalPastDeadlineAlert>());
    expect((alerts[1] as CertificateDueAlert).accountId, 'c1');
    expect((alerts[2] as CertificateDueAlert).accountId, 'c5');
  });

  test('malformed dates are skipped', () {
    final alerts = SavingsAlerts.select(
      goals: const [],
      certificates: [_cert('c1', maturityOn: 'bad')],
      today: _today,
    );
    expect(alerts, isEmpty);
  });
}
