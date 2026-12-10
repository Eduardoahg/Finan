import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_loan_repository.dart';
import 'domain/loan.dart';
import 'domain/loan_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
LoanRepository loanRepository(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  final counterparties = ref.watch(counterpartyRepositoryProvider);
  return DriftLoanRepository(
    db,
    clock,
    ids,
    DriftTransactionRepository(db, clock, ids, counterparties),
    counterparties,
  );
}

@riverpod
Stream<List<Loan>> loans(Ref ref) => ref.watch(loanRepositoryProvider).watchLoans();

@riverpod
Stream<List<(Loan, LoanInstallment)>> openInstallments(Ref ref) =>
    ref.watch(loanRepositoryProvider).watchOpenInstallments();
