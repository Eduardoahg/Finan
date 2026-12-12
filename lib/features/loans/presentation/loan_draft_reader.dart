import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account.dart';
import '../domain/loan.dart';
import '../domain/loan_rate.dart';
import 'loan_more_terms_state.dart';

/// Raw form inputs of the loan form, turned into a [LoanDraft].
class LoanDraftReader {
  const LoanDraftReader({
    required this.id,
    required this.name,
    required this.counterparty,
    required this.direction,
    required this.currencyCode,
    required this.principal,
    required this.rate,
    required this.rateEntry,
    required this.openEnded,
    required this.method,
    required this.term,
    required this.frequency,
    required this.intervalDays,
    required this.startOn,
    required this.firstDueOn,
    required this.paymentAccount,
    required this.disbursement,
    required this.disbursementAmount,
    required this.alreadyPaid,
    required this.notes,
    required this.more,
    required this.accounts,
  });

  final String? id;
  final String name;
  final String counterparty;
  final LoanDirection direction;
  final String currencyCode;
  final String principal;
  final String rate;
  final RateEntry rateEntry;
  final bool openEnded;
  final InterestMethod method;
  final String term;
  final LoanFrequency frequency;
  final String intervalDays;
  final DateTime startOn;
  final DateTime? firstDueOn;
  final Account? paymentAccount;
  final bool disbursement;
  final String disbursementAmount;
  final String alreadyPaid;
  final String notes;
  final LoanMoreTermsState more;

  /// Every account by id (to read the pledged savings amounts).
  final Map<String, Account> accounts;

  bool get _interestOnly => !openEnded && method == InterestMethod.interestOnly;

  /// Parses the inputs. With [l10n] (strict) a malformed field is recorded in
  /// [errors] and null is returned; without it (preview) malformed fields
  /// fall back to neutral values.
  LoanDraft? read(Map<String, String> errors, {AppLocalizations? l10n}) {
    final strict = l10n != null;
    final currency = Currency.tryParse(currencyCode) ?? Currency.of('DOP');
    final principalParsed = MoneyParser.parse(principal, currency);
    if (!principalParsed.isOk && strict) errors['principal'] = principalParsed.message!;

    var rateBp = 0;
    if (rate.trim().isNotEmpty) {
      // Scale 2: "12.5" -> 1250 bp, never through a double.
      final parsed = DecimalParser.parseScaled(rate, 2);
      if (parsed.isOk) {
        rateBp = parsed.value!;
      } else if (strict) {
        errors['rate'] = l10n.loanFormInvalidRate;
      }
    }

    // Annual rate stored; a per-period rate converts exactly or fails.
    final frequencyDays = frequency == LoanFrequency.custom
        ? int.tryParse(intervalDays.trim())
        : null;
    var rateKnown = true;
    if (rateEntry == RateEntry.perPeriod) {
      final annual = LoanRate.toAnnualBp(rateBp, frequency, frequencyDays);
      if (annual == null) {
        rateKnown = false;
        if (strict) errors['rate'] = l10n.loanFormRateNotExact;
      } else {
        rateBp = annual;
      }
    }
    if (!rateKnown && !strict) return null;

    int? termCount;
    if (!openEnded && !_interestOnly) {
      termCount = int.tryParse(term.trim());
      if (termCount == null && strict) errors['term'] = l10n.loanFormInvalidTerm;
    }
    int? days;
    if (frequency == LoanFrequency.custom) {
      days = int.tryParse(intervalDays.trim());
      if (days == null && strict) errors['intervalDays'] = l10n.loanFormInvalidTerm;
    }
    final paid = alreadyPaid.trim().isEmpty ? 0 : int.tryParse(alreadyPaid.trim());
    if (paid == null && strict) errors['alreadyPaid'] = l10n.loanFormInvalidTerm;

    int? disbursementMinor;
    final account = paymentAccount;
    if (disbursement && account != null && account.currencyCode != currencyCode) {
      final parsed = MoneyParser.parse(disbursementAmount, account.currency);
      if (parsed.isOk) {
        disbursementMinor = parsed.value;
      } else if (strict) {
        errors['disbursementAmount'] = parsed.message!;
      }
    }
    final payable = direction == LoanDirection.payable;
    final who = counterparty.trim();
    final note = notes.trim();
    final first = firstDueOn;
    final base = LoanDraft(
      id: id,
      name: name,
      direction: direction,
      counterpartyName: who.isEmpty ? null : who,
      currencyCode: currencyCode,
      principalMinor: principalParsed.value ?? 0,
      interestRateBp: rateBp,
      interestMethod: openEnded ? InterestMethod.none : method,
      termCount: termCount,
      frequency: frequency,
      intervalDays: days,
      startOn: LocalDates.format(startOn),
      firstDueOn: openEnded || first == null ? null : LocalDates.format(first),
      paymentAccountId: account?.id,
      notes: note.isEmpty ? null : note,
      recordDisbursement: disbursement && account != null,
      disbursementAccountAmountMinor: disbursementMinor,
      alreadyPaidCount: paid ?? 0,
      rateEntry: rateEntry,
    );
    final full = more.applyTo(
      base,
      errors,
      l10n: l10n,
      currency: currency,
      payable: payable,
      accounts: accounts,
    );
    if (errors.isNotEmpty && strict) return null;
    return full;
  }
}
