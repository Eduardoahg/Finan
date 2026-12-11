import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/notifications/notice_hub.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/data/savings_notice_sync.dart';
import 'package:finan_app/features/savings/domain/savings_notice_builder.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

class _Recorder implements NotificationScheduler {
  final calls = <List<ScheduledNotice>>[];

  @override
  Future<void> sync(List<ScheduledNotice> notices) async => calls.add(notices);
}

class _Texts implements SavingsNoticeTexts {
  @override
  String goalBehindTitle() => 'behind';
  @override
  String goalBehindBody(String goalName) => goalName;
  @override
  String certificateSoonTitle() => 'soon';
  @override
  String certificateTodayTitle() => 'today';
  @override
  String certificateBody(String accountName, String date) => '$accountName $date';
}

void main() {
  test('syncs behind goals and maturing certificates into the savings source', () async {
    final clock = FakeClock(DateTime(2026, 12, 10, 8));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ids = IdGenerator();
    final accounts = DriftAccountRepository(db, clock, ids);
    final txs = DriftTransactionRepository(
      db,
      clock,
      ids,
      DriftCounterpartyRepository(db, clock, ids),
    );
    final goals = DriftGoalRepository(db, clock, ids, txs);
    final savings = DriftSavingsRepository(db, clock, ids);

    Future<Account> account(String name) async => ok(
      await accounts.save(
        Account(
          id: '',
          name: name,
          type: AccountType.savings,
          currencyCode: 'DOP',
          openingBalanceMinor: 0,
          openingDate: DateTime(2026, 6, 20),
        ),
      ),
    );
    final home = await account('Alcancia');
    ok(
      await goals.save(
        GoalDraft(
          name: 'Viaje',
          targetMinor: 100000,
          currencyCode: 'DOP',
          accountId: home.id,
          startOn: '2026-01-01',
          deadline: '2026-12-31',
        ),
      ),
    );
    final cd = await account('CD');
    ok(
      await savings.saveProfile(
        SavingsProfileDraft(
          accountId: cd.id,
          institution: SavingsInstitution.bank,
          kind: SavingsKind.certificate,
          compounding: Compounding.atMaturity,
          startOn: '2026-06-20',
          termMonths: 6,
          autoRenew: false,
          payout: CertificatePayout.reinvest,
          earlyPenaltyBp: 0,
          initialRateBp: 500,
          initialRateFrom: '2026-06-20',
        ),
      ),
    );

    final scheduler = _Recorder();
    final hub = NoticeHub(scheduler);
    await hub.update(NoticeHub.requiredSource, const []);
    final sync = SavingsNoticeSync(goals, savings, accounts, clock, hub, _Texts.new);

    await Future.wait([sync.sync(), sync.sync()]);

    final last = scheduler.calls.last;
    expect(last.map((n) => n.title), ['soon', 'today', 'behind']);
    expect(last.map((n) => n.at), [
      DateTime(2026, 12, 15, 9),
      DateTime(2026, 12, 20, 9),
      DateTime(2027, 1, 1, 9),
    ]);
  });
}
