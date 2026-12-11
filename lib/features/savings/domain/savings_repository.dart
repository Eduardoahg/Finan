import '../../../core/result/result.dart';
import 'interest_engine.dart';
import 'savings_profile.dart';

/// What the interest estimate needs to know about an account, from a day on.
final class AccountActivity {
  const AccountActivity({
    required this.openingBalanceMinor,
    required this.changes,
    required this.realInterestByMonth,
  });

  /// Balance at the close of the day before `from`.
  final int openingBalanceMinor;

  /// Balance movements dated `from` or later, in no particular order.
  final List<BalanceChange> changes;

  /// `YYYY-MM` -> Σ income recorded in the interest category, from `from` on.
  final Map<String, int> realInterestByMonth;
}

abstract interface class SavingsRepository {
  /// The live profile of [accountId], or null when it has none.
  Stream<SavingsProfile?> watchProfile(String accountId);

  /// Live rate history of [accountId], oldest `effectiveOn` first.
  Stream<List<SavingsRate>> watchRates(String accountId);

  Stream<List<SavingsProfile>> watchProfiles();

  /// Creates the profile and its first rate (`initialRateBp` effective
  /// `initialRateFrom`) in one DB transaction, or updates the account's
  /// existing profile (the rate history is then left alone: use [addRate]).
  /// Never writes ledger transactions.
  Future<Result<SavingsProfile>> saveProfile(SavingsProfileDraft d);

  /// Soft-deletes the profile and its rates.
  Future<Result<void>> deleteProfile(String accountId);

  Future<Result<SavingsRate>> addRate(
    String accountId, {
    required int rateBp,
    required String effectiveOn,
  });

  /// The account's only rate cannot be deleted.
  Future<Result<void>> deleteRate(String rateId);

  /// Id of the income category that holds recorded interest ("Intereses y
  /// comisiones"), created if missing.
  Future<Result<String>> interestCategoryId();

  /// Balance and recorded interest of [accountId] from [from] (`YYYY-MM-DD`).
  /// The recorded interest of a certificate paying to another account comes
  /// from that account.
  Stream<AccountActivity> watchActivity(String accountId, {required String from});
}
