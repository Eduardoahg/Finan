import '../../../core/result/result.dart';
import 'loan.dart';
import 'loan_terms_extra.dart';
import 'payment_split.dart';

abstract interface class LoanRepository {
  Stream<List<Loan>> watchLoans();

  Stream<Loan?> watchLoan(String id);

  Stream<List<LoanInstallment>> watchInstallments(String loanId);

  /// Live payments in recording order (`createdAt`, then id): the last
  /// revertible one is what [deleteLastPayment] undoes (R29).
  Stream<List<LoanPayment>> watchPayments(String loanId);

  /// Unpaid installments (`due` / `partial`) of active loans, oldest first.
  Stream<List<(Loan, LoanInstallment)>> watchOpenInstallments();

  /// Σ parts of the live installment payments of [loanId] (all loans when
  /// null), by installment id: what each part of a row received (R25).
  Stream<Map<String, SplitParts>> watchRecordedParts([String? loanId]);

  /// Σ `fee_minor` of the live `installment`-kind payments of [loanId], by
  /// installment id: the late fees already charged on each installment, so a
  /// new proposal only asks for what is not charged yet.
  Stream<Map<String, int>> watchChargedLateFees(String loanId);

  /// Annual rate changes of [loanId], oldest first.
  Stream<List<LoanRateChange>> watchRateChanges(String loanId);

  Stream<List<LoanInsurance>> watchInsurances(String loanId);

  Stream<List<LoanGuarantee>> watchGuarantees(String loanId);

  /// Σ live guarantees of `active` loans, by savings account id.
  Stream<Map<String, int>> watchCommittedByAccount();

  /// Creates the hidden loan account, the loan, its installments and the
  /// optional disbursement in one DB transaction.
  Future<Result<Loan>> create(LoanDraft d);

  /// Updates the loan [LoanDraft.id]. Name, counterparty, payment account,
  /// notes, late fee, prepayment penalty, collateral and guarantees are always
  /// editable; financial terms and insurances only while no payment exists.
  /// The closing cost never changes.
  Future<Result<Loan>> update(LoanDraft d);

  /// Soft-deletes the loan with its installments, payments, transactions
  /// and hidden account.
  Future<Result<void>> delete(String id);

  /// Pays the oldest open installment. [parts] are in the loan currency;
  /// their sum may not exceed what is left of that installment.
  /// [accountAmountMinor] (what left or entered the payment account) is
  /// required iff the payment account uses another currency. [fxRateE8] is
  /// the rate payment-account currency → base; null looks up the last known
  /// rate on or before [paidOn]. Returns the payment id.
  ///
  /// [SplitParts.feeMinor] is the late fee: an out-of-installment charge. It
  /// never counts toward the installment. A positive [extraPrincipalMinor]
  /// also records an `extra` payment (with [extraFeeMinor] as its penalty and
  /// [extraMode]) in the same DB transaction; [accountAmountMinor] then covers
  /// both and is split between them in proportion to their loan-currency
  /// totals.
  Future<Result<String>> payInstallment(
    String loanId, {
    required SplitParts parts,
    required String paidOn,
    int extraPrincipalMinor = 0,
    ExtraPaymentMode extraMode = ExtraPaymentMode.reduceTerm,
    int extraFeeMinor = 0,
    int? accountAmountMinor,
    int? fxRateE8,
  });

  /// Extra principal payment (capped at the remaining principal) with an
  /// optional prepayment penalty [feeMinor]. The open installments are
  /// recomputed with [mode]; interest-only loans recompute their open interest.
  Future<Result<String>> payExtra(
    String loanId, {
    required int principalMinor,
    required ExtraPaymentMode mode,
    required String paidOn,
    int feeMinor = 0,
    int? accountAmountMinor,
    int? fxRateE8,
  });

  /// Payment on a loan without term (principal and optional interest).
  Future<Result<String>> recordUnscheduled(
    String loanId, {
    required int principalMinor,
    int interestMinor = 0,
    required String paidOn,
    int? accountAmountMinor,
    int? fxRateE8,
  });

  /// Gives up a receivable: an adjustment brings its account to 0.
  Future<Result<void>> writeOff(String loanId);

  /// Reverts the most recent payment (installment, extra or write-off).
  Future<Result<void>> deleteLastPayment(String loanId);
}
