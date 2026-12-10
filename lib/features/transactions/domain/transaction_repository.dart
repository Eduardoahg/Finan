import '../../../core/result/result.dart';
import 'transaction_entry.dart';

/// Income and expense totals in base currency (transfers excluded).
typedef PeriodTotals = ({int incomeBaseMinor, int expenseBaseMinor});

abstract interface class TransactionRepository {
  Stream<List<TransactionEntry>> watchTransactions({String? accountId, int limit = 500});

  Future<TransactionEntry?> getById(String id);

  /// Validates and stores the draft. Creates it when `draft.id` is null.
  Future<Result<TransactionEntry>> save(TransactionDraft draft);

  Future<Result<void>> delete(String id);

  Future<Result<void>> restore(String id);

  /// Totals for local dates in [from, to] inclusive.
  Stream<PeriodTotals> watchTotals({required DateTime from, required DateTime to});

  /// Most recent stored rate from → to, if any.
  Future<int?> latestRate(String fromCurrency, String toCurrency);

  /// Creates an adjustment so that the account balance becomes [targetMinor].
  Future<Result<void>> adjustBalance({
    required String accountId,
    required int currentBalanceMinor,
    required int targetMinor,
    required DateTime when,
    int? fxRateE8,
  });
}
