import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../accounts/providers.dart';
import '../categories/domain/category.dart';
import '../categories/providers.dart';
import '../counterparties/providers.dart';
import 'data/drift_transaction_repository.dart';
import 'domain/transaction_entry.dart';
import 'domain/transaction_filter.dart';
import 'domain/transaction_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
TransactionRepository transactionRepository(Ref ref) => DriftTransactionRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
  ref.watch(counterpartyRepositoryProvider),
);

/// The newest transactions of a list, and whether older ones were left out.
typedef TransactionPage = ({List<TransactionEntry> entries, bool hasMore});

/// How many transactions a list loads: the transactions screen, or the
/// account detail of [accountId]. Back to the first step when it closes.
@riverpod
class TransactionListLimit extends _$TransactionListLimit {
  int get _step => accountId == null ? 2000 : 500;

  @override
  int build({String? accountId}) => _step;

  void more() => state += _step;
}

/// One row more than [limit] was asked for, to know whether there are more.
TransactionPage _page(List<TransactionEntry> rows, int limit) =>
    (entries: rows.length > limit ? rows.sublist(0, limit) : rows, hasMore: rows.length > limit);

/// The newest transactions of every account.
@riverpod
Stream<List<TransactionEntry>> transactions(Ref ref) =>
    ref.watch(transactionRepositoryProvider).watchTransactions();

/// The transactions of one account, for its detail.
@riverpod
Stream<TransactionPage> accountTransactions(Ref ref, String accountId) {
  final limit = ref.watch(transactionListLimitProvider(accountId: accountId));
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(accountId: accountId, limit: limit + 1)
      .map((rows) => _page(rows, limit));
}

@riverpod
Future<TransactionEntry?> transactionById(Ref ref, String id) =>
    ref.watch(transactionRepositoryProvider).getById(id);

/// Category ids most recently used by transactions of [kind], newest first.
@riverpod
Stream<List<String>> recentCategoryIds(Ref ref, TransactionKind kind) =>
    ref.watch(transactionRepositoryProvider).watchRecentCategoryIds(kind);

/// Ids of the accounts the person used last, newest first: where forms start.
@riverpod
Stream<List<String>> recentAccountIds(Ref ref) =>
    ref.watch(transactionRepositoryProvider).watchRecentAccountIds();

/// Income/expense of the current calendar month in base currency.
@riverpod
Stream<PeriodTotals> currentMonthTotals(Ref ref) {
  final now = ref.watch(clockProvider).now();
  final from = DateTime(now.year, now.month);
  final to = DateTime(now.year, now.month + 1, 0);
  return ref.watch(transactionRepositoryProvider).watchTotals(from: from, to: to);
}

/// Filter currently applied on the transactions screen.
@Riverpod(keepAlive: true)
class ActiveTransactionFilter extends _$ActiveTransactionFilter {
  @override
  TransactionFilter build() => const TransactionFilter();

  void set(TransactionFilter filter) => state = filter;

  void setText(String text) => state = state.copyWith(text: text);

  void clear() => state = TransactionFilter(text: state.text);
}

/// True while something outside the transactions screen (the `/` shortcut)
/// waits for its search box to take the focus.
@Riverpod(keepAlive: true)
class TransactionSearchRequest extends _$TransactionSearchRequest {
  @override
  bool build() => false;

  void request() => state = true;

  void done() => state = false;
}

/// Transactions matching the active filter (SQL + in-memory criteria).
@riverpod
Stream<TransactionPage> filteredTransactions(Ref ref) {
  final limit = ref.watch(transactionListLimitProvider());
  final filter = ref.watch(activeTransactionFilterProvider);
  final categories = ref.watch(categoriesByIdProvider);
  final accounts = ref.watch(accountsByIdProvider);

  // A selected parent category also matches its subcategories.
  final expandedCategories = {
    ...filter.categoryIds,
    for (final c in categories.values)
      if (c.parentId != null && filter.categoryIds.contains(c.parentId)) c.id,
  };
  final sqlFilter = filter.copyWith(categoryIds: expandedCategories);
  final counterparty = (filter.counterparty ?? '').trim().toLowerCase();

  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(filter: sqlFilter, limit: limit + 1)
      .map((rows) {
        final page = _page(rows, limit);
        final entries = page.entries
            .where((e) {
              if (counterparty.isNotEmpty &&
                  !(e.counterpartyName ?? '').toLowerCase().contains(counterparty)) {
                return false;
              }
              final category = e.categoryId == null ? null : categories[e.categoryId];
              return filter.matchesInMemory(
                e,
                searchableText: [
                  e.description,
                  e.note ?? '',
                  e.counterpartyName ?? '',
                  accounts[e.accountId]?.name ?? '',
                  accounts[e.toAccountId]?.name ?? '',
                  if (category != null) categoryPath(category, categories),
                  ...e.tags,
                ].join(' '),
              );
            })
            .toList(growable: false);
        return (entries: entries, hasMore: page.hasMore);
      });
}
