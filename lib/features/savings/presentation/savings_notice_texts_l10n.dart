import '../../../l10n/app_localizations.dart';
import '../domain/savings_notice_builder.dart';

/// [SavingsNoticeTexts] backed by generated localizations.
class L10nSavingsNoticeTexts implements SavingsNoticeTexts {
  const L10nSavingsNoticeTexts(this._l10n);

  final AppLocalizations _l10n;

  @override
  String goalBehindTitle() => _l10n.savingsNoticeGoalBehindTitle;

  @override
  String goalBehindBody(String goalName) => _l10n.savingsNoticeGoalBehindBody(goalName);

  @override
  String certificateSoonTitle() => _l10n.savingsNoticeCertificateSoonTitle;

  @override
  String certificateTodayTitle() => _l10n.savingsNoticeCertificateTodayTitle;

  @override
  String certificateBody(String accountName, String date) =>
      _l10n.savingsNoticeCertificateBody(accountName, date);
}
