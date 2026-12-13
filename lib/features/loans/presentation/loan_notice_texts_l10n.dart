import '../../../l10n/app_localizations.dart';
import '../domain/loan_notice_builder.dart';

/// [LoanNoticeTexts] backed by generated localizations.
class L10nLoanNoticeTexts implements LoanNoticeTexts {
  const L10nLoanNoticeTexts(this._l10n);

  final AppLocalizations _l10n;

  @override
  String installmentSoonTitle() => _l10n.loanNoticeInstallmentSoonTitle;

  @override
  String installmentTodayTitle() => _l10n.loanNoticeInstallmentTodayTitle;

  @override
  String installmentBody(String loanName, String date) =>
      _l10n.loanNoticeInstallmentBody(loanName, date);

  @override
  String cardSoonTitle() => _l10n.loanNoticeCardSoonTitle;

  @override
  String cardTodayTitle() => _l10n.loanNoticeCardTodayTitle;

  @override
  String cardBody(String cardName, String date) => _l10n.loanNoticeCardBody(cardName, date);
}
