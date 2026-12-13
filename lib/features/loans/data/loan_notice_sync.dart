import '../../../core/logging/app_logger.dart';
import '../../../core/notifications/notice_hub.dart';
import '../../../core/utils/clock.dart';
import '../../accounts/domain/account_repository.dart';
import '../../cards/domain/card_repository.dart';
import '../../dashboard/domain/net_worth.dart';
import '../domain/loan_notice_builder.dart';
import '../domain/loan_repository.dart';

/// Hub source names of loan installments and card payments.
const loansNoticeSource = 'loans';
const cardsNoticeSource = 'cards';

/// Rebuilds the loan and card notices from the current data and hands them
/// to the hub, replacing only those two sources.
class LoanNoticeSync {
  LoanNoticeSync(this._loans, this._accounts, this._cards, this._clock, this._hub, this._texts);

  final LoanRepository _loans;
  final AccountRepository _accounts;
  final CardRepository _cards;
  final Clock _clock;
  final NoticeHub _hub;
  final LoanNoticeTexts Function() _texts;

  Future<void>? _inFlight;
  bool _again = false;

  /// Never throws; failures are logged only. Runs one at a time: a call
  /// made while one runs schedules a single re-run after it (coalesced), so
  /// the last snapshot read is always the newest and an older one can never
  /// overwrite it. The returned future completes after that re-run.
  Future<void> sync() {
    final running = _inFlight;
    if (running != null) {
      _again = true;
      return running;
    }
    return _inFlight = _loop();
  }

  Future<void> _loop() async {
    try {
      do {
        _again = false;
        await _syncOnce();
      } while (_again);
    } finally {
      _inFlight = null;
    }
  }

  Future<void> _syncOnce() async {
    try {
      final now = _clock.now();
      final open = await _loans.watchOpenInstallments().first;
      final accounts = await _accounts.watchAccounts().first;
      final cycles = await _cards.watchCycles().first;
      final built = LoanNoticeBuilder.build(
        open: open,
        cards: upcomingCardPayments(accounts, cycles, now),
        now: now,
        texts: _texts(),
      );
      await _hub.update(loansNoticeSource, built.loans);
      await _hub.update(cardsNoticeSource, built.cards);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Loan notice sync failed', error, stackTrace);
    }
  }
}
