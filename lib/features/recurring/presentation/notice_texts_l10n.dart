import '../../../l10n/app_localizations.dart';
import '../domain/notice_builder.dart';
import '../domain/pending_occurrence.dart';

/// [NoticeTexts] backed by generated localizations.
class L10nNoticeTexts implements NoticeTexts {
  const L10nNoticeTexts(this._l10n);

  final AppLocalizations _l10n;

  @override
  String dueTitle() => _l10n.recurringDueNoticeTitle;

  @override
  String dueBody(String name, String date, {required bool automatic}) => automatic
      ? _l10n.recurringDueNoticeAuto(name, date)
      : _l10n.recurringDueNoticeAsk(name, date);

  @override
  String title() => _l10n.recurringNoticeTitle;

  @override
  String lastChanceTitle() => _l10n.recurringNoticeLastChanceTitle;

  @override
  String body(String name, String date, String reason) =>
      _l10n.recurringNoticeBody(name, date, reason);

  @override
  String lastChanceBody(String name, String date, String reason, String amount) =>
      _l10n.recurringNoticeLastChanceBody(name, date, amount, reason);

  @override
  String reason(PendingReason reason, {required String from, required String to}) =>
      switch (reason) {
        PendingReason.paused => _l10n.recurringReasonPaused,
        PendingReason.awaitingConfirmation => _l10n.recurringReasonAwaiting,
        PendingReason.missingRate => _l10n.recurringReasonMissingRate(from, to),
        PendingReason.staleRate => _l10n.recurringReasonStaleRate(from, to),
        PendingReason.missingToAmount => _l10n.recurringReasonMissingToAmount,
        PendingReason.accountArchived => _l10n.recurringReasonAccountArchived,
        PendingReason.accountMissing => _l10n.recurringReasonAccountMissing,
        PendingReason.categoryMissing => _l10n.recurringReasonCategoryMissing,
        PendingReason.currencyMismatch => _l10n.recurringReasonCurrencyMismatch,
        PendingReason.invalid => _l10n.recurringReasonInvalid,
      };
}
