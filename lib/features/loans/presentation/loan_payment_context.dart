import '../../accounts/domain/account.dart';
import '../domain/loan.dart';
import '../domain/loan_payment_defaults.dart';
import '../domain/loan_terms_extra.dart';
import '../domain/payment_split.dart';

/// Everything a payment sheet needs about a loan, loaded once.
class LoanPaymentContext {
  const LoanPaymentContext({
    required this.loan,
    required this.installments,
    required this.payments,
    required this.account,
    required this.baseCurrency,
    required this.today,
    this.rateChanges = const [],
  });

  final Loan loan;
  final List<LoanInstallment> installments;
  final List<LoanPayment> payments;

  /// The loan's payment account.
  final Account account;
  final String baseCurrency;

  /// Local `YYYY-MM-DD`.
  final String today;

  /// Live rate changes: an extra payment replans at the rate in force.
  final List<LoanRateChange> rateChanges;

  LoanInstallment? get oldestOpen => LoanPaymentDefaults.oldestOpen(installments);

  /// max(today, latest payment), never before the loan's start; the user
  /// may pick an earlier date down to the start (R29).
  String get defaultPaidOn {
    final date = LoanPaymentDefaults.paidOn(today, payments);
    return date.compareTo(loan.startOn) < 0 ? loan.startOn : date;
  }

  /// The payment account uses another currency than the loan.
  bool get cross => account.currencyCode != loan.currencyCode;

  /// The user must state the payment account's rate to the base: its
  /// currency is not the base, and the loan side is not the base either
  /// (then the repository derives it from the two amounts, R24).
  bool get needsRate =>
      account.currencyCode != baseCurrency && !(cross && loan.currencyCode == baseCurrency);

  /// Paid per part of [installment], from its payment rows (R25).
  SplitParts paidFor(LoanInstallment installment) =>
      PaymentSplit.paid(installment, recorded: PaymentSplit.recorded(installment.id, payments));
}
