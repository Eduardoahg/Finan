import '../../../core/result/result.dart';
import 'account.dart';

abstract interface class AccountRepository {
  /// Loan accounts (`loanPayable` / `loanReceivable`) are hidden unless
  /// [includeLoanAccounts] is true; they are managed through loans.
  Stream<List<AccountWithBalance>> watchAccounts({
    bool includeArchived = false,
    bool includeLoanAccounts = false,
  });

  Stream<AccountWithBalance?> watchAccount(String id);

  /// Creates the account when [account.id] is empty, otherwise updates it.
  Future<Result<Account>> save(Account account);

  Future<Result<void>> setArchived(String id, {required bool archived});

  /// Makes the live cash account [id] the main wallet of its currency, instead
  /// of any other, or just a wallet again when [main] is false.
  Future<Result<void>> setMainWallet(String id, {required bool main});

  /// Soft-deletes the account. Refuses with a `ValidationFailure` keyed by
  /// an [AccountDeleteRefusal] when it still has transactions or live goals,
  /// receives a certificate's interest, or a recurring movement or an active
  /// loan uses it.
  Future<Result<void>> delete(String id);
}

/// Field keys of the `ValidationFailure` [AccountRepository.delete] returns
/// when it refuses; the UI shows its own text for each.
abstract final class AccountDeleteRefusal {
  static const String hasTransactions = 'hasTransactions';
  static const String hasGoals = 'hasGoals';
  static const String paysCertificateInterest = 'paysCertificateInterest';
  static const String hasRecurring = 'hasRecurring';
  static const String hasLoans = 'hasLoans';
}
