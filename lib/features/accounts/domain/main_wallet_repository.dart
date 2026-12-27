import '../../../core/result/result.dart';

/// Remembers, on this device, the cash account that receives withdrawals when
/// there are several: one per currency.
abstract interface class MainWalletRepository {
  /// Account id by currency code. An id may be stale: whoever uses it checks
  /// that the account is still a live cash one of that currency.
  Stream<Map<String, String>> watch();

  /// Refuses an account that is not a live cash one in [currencyCode].
  Future<Result<void>> set(String currencyCode, String accountId);

  Future<Result<void>> clear(String currencyCode);
}
