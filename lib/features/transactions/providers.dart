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

@riverpod
Stream<List<TransactionEntry>> transactions(Ref ref, {String? accountId}) =>
    ref.watch(transactionRepositoryProvider).watchTransactions(accountId: accountId);

@riverpod
Future<TransactionEntry?> transactionById(Ref ref, String id) =>
    ref.watch(transactionRepositoryProvider).getById(id);

/// Category ids most recently used by transactions of [kind], newest first.
@riverpod
Stream<List<String>> recentCategoryIds(Ref ref, TransactionKind kind) =>
    ref.watch(transactionRepositoryProvider).watchRecentCategoryIds(kind);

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
Stream<List<TransactionEntry>> filteredTransactions(Ref ref) {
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
      .watchTransactions(filter: sqlFilter, limit: 2000)
      .map(
        (list) => list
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
            .toList(growable: false),
      );
}
