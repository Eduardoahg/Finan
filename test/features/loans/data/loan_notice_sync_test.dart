import 'package:finan_app/core/notifications/notice_hub.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/cards/data/drift_card_repository.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/loans/data/drift_loan_repository.dart';
import 'package:finan_app/features/loans/data/loan_notice_sync.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_notice_builder.dart';
import 'package:finan_app/features/recurring/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

class _Recorder implements NotificationScheduler {
  final calls = <List<ScheduledNotice>>[];

  @override
  Future<void> sync(List<ScheduledNotice> notices) async => calls.add(notices);
}

/// The first read is slow and returns the stale (empty) snapshot; later
/// reads are immediate and see the database.
class _SlowFirstRead extends DriftLoanRepository {
  _SlowFirstRead(super.db, super.clock, super.ids, super.txs, super.counterparties);

  var _reads = 0;

  @override
  Stream<List<(Loan, LoanInstallment)>> watchOpenInstallments() {
    if (_reads++ == 0) {
      return Stream.fromFuture(
        Future.delayed(const Duration(milliseconds: 50), () => <(Loan, LoanInstallment)>[]),
      );
    }
    return super.watchOpenInstallments();
  }
}

class _Texts implements LoanNoticeTexts {
  @override
  String installmentSoonTitle() => 'soon';

  @override
  String installmentTodayTitle() => 'today';

  @override
  String installmentBody(String loanName, String date) => '$loanName $date';

  @override
  String cardSoonTitle() => 'card';

  @override
  String cardTodayTitle() => 'card today';

  @override
  String cardBody(String cardName, String date) => '$cardName $date';
}

void main() {
  test('overlapping syncs end with the newest snapshot', () async {
    final f = LoanFixture(DateTime(2026, 12, 10, 9));
    addTearDown(f.close);
    final pay = await f.newAccount('DOP');
    ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));

    final scheduler = _Recorder();
    final hub = NoticeHub(scheduler);
    await hub.update(NoticeHub.requiredSource, const []);
    final ids = IdGenerator();
    final repo = _SlowFirstRead(
      f.db,
      f.clock,
      ids,
      f.txs,
      DriftCounterpartyRepository(f.db, f.clock, ids),
    );
    final sync = LoanNoticeSync(
      repo,
      f.accounts,
      DriftCardRepository(f.db, f.clock, ids),
      f.clock,
      hub,
      _Texts.new,
    );

    await Future.wait([sync.sync(), sync.sync()]);

    expect(scheduler.calls.last, isNotEmpty);
  });
}
