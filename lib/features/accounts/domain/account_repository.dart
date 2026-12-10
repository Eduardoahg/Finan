import '../../../core/result/result.dart';
import 'account.dart';

abstract interface class AccountRepository {
  Stream<List<AccountWithBalance>> watchAccounts({bool includeArchived = false});

  Stream<AccountWithBalance?> watchAccount(String id);

  /// Creates the account when [account.id] is empty, otherwise updates it.
  Future<Result<Account>> save(Account account);

  Future<Result<void>> setArchived(String id, {required bool archived});

  /// Soft-deletes the account. Fails if it still has transactions.
  Future<Result<void>> delete(String id);
}
