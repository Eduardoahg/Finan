import '../../accounts/domain/account.dart';
import '../domain/loan.dart';
import '../domain/loan_payment_defaults.dart';

/// Everything a payment sheet needs about a loan, loaded once.
class LoanPaymentContext {
  const LoanPaymentContext({
    required this.loan,
    required this.installments,
    required this.payments,
    required this.account,
    required this.baseCurrency,
    required this.today,
  });

  final Loan loan;
  final List<LoanInstallment> installments;
  final List<LoanPayment> payments;

  /// The loan's payment account.
  final Account account;
  final String baseCurrency;

  /// Local `YYYY-MM-DD`.
  final String today;

  LoanInstallment? get oldestOpen => LoanPaymentDefaults.oldestOpen(installments);

  /// max(today, latest payment): a payment cannot predate the last one.
  String get defaultPaidOn => LoanPaymentDefaults.paidOn(today, payments);

  /// The payment account uses another currency than the loan.
  bool get cross => account.currencyCode != loan.currencyCode;

  /// The payment account's movements need a rate to the base currency.
  bool get needsRate => account.currencyCode != baseCurrency;
}
