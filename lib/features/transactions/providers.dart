import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import 'data/drift_transaction_repository.dart';
import 'domain/transaction_entry.dart';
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

/// Income/expense of the current calendar month in base currency.
@riverpod
Stream<PeriodTotals> currentMonthTotals(Ref ref) {
  final now = ref.watch(clockProvider).now();
  final from = DateTime(now.year, now.month);
  final to = DateTime(now.year, now.month + 1, 0);
  return ref.watch(transactionRepositoryProvider).watchTotals(from: from, to: to);
}
