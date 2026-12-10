import '../../../core/result/result.dart';
import 'loan.dart';

abstract interface class LoanRepository {
  Stream<List<Loan>> watchLoans();

  Stream<Loan?> watchLoan(String id);

  Stream<List<LoanInstallment>> watchInstallments(String loanId);

  Stream<List<LoanPayment>> watchPayments(String loanId);

  /// Unpaid installments (`due` / `partial`) of active loans, oldest first.
  Stream<List<(Loan, LoanInstallment)>> watchOpenInstallments();

  /// Creates the hidden loan account, the loan, its installments and the
  /// optional disbursement in one DB transaction.
  Future<Result<Loan>> create(LoanDraft d);

  /// Updates the loan [LoanDraft.id]. Name, counterparty, payment account
  /// and notes are always editable; financial terms only while no payment
  /// exists.
  Future<Result<Loan>> update(LoanDraft d);

  /// Soft-deletes the loan with its installments, payments, transactions
  /// and hidden account.
  Future<Result<void>> delete(String id);
}
