import '../../../core/result/result.dart';
import 'transaction_entry.dart';
import 'transaction_filter.dart';

/// Income and expense totals in base currency (transfers excluded).
typedef PeriodTotals = ({int incomeBaseMinor, int expenseBaseMinor});

abstract interface class TransactionRepository {
  /// Newest first. SQL applies dates, kinds, accounts, categories, sources
  /// and amounts; text, tags and counterparty are applied by the caller via
  /// [TransactionFilter.matchesInMemory].
  Stream<List<TransactionEntry>> watchTransactions({
    String? accountId,
    TransactionFilter filter = const TransactionFilter(),
    int limit = 500,
  });

  Future<TransactionEntry?> getById(String id);

  /// Validates and stores the draft. Creates it when `draft.id` is null.
  Future<Result<TransactionEntry>> save(TransactionDraft draft);

  Future<Result<void>> delete(String id);

  Future<Result<void>> restore(String id);

  /// Distinct category ids used by live transactions of [kind], most recently
  /// used first (latest `occurredAt`, then `createdAt`). At most [limit].
  Stream<List<String>> watchRecentCategoryIds(TransactionKind kind, {int limit = 6});

  /// Accounts of the movements the person wrote, the last written first.
  /// Recurring and imported movements and balance adjustments do not count.
  Stream<List<String>> watchRecentAccountIds();

  /// Totals for local dates in [from, to] inclusive.
  Stream<PeriodTotals> watchTotals({required DateTime from, required DateTime to});

  /// Which of [refs] already exist as `externalRef` (import dedupe).
  Future<Set<String>> existingExternalRefs(Iterable<String> refs);

  /// Rate from → to in force today; with only future rates, the nearest one.
  Future<int?> latestRate(String fromCurrency, String toCurrency);

  /// Most recent non-deleted rate from → to with `effectiveOn` <= [onDate]
  /// (local `YYYY-MM-DD`), if any.
  Future<({int rateE8, String effectiveOn})?> rateOnOrBefore(String from, String to, String onDate);

  /// Creates an adjustment so that the account balance, as it is when this
  /// runs, becomes [targetMinor].
  Future<Result<void>> adjustBalance({
    required String accountId,
    required int targetMinor,
    required DateTime when,
    int? fxRateE8,
  });
}
