import 'dart:ui' show Locale;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../../l10n/app_localizations.dart';
import '../accounts/providers.dart';
import '../counterparties/providers.dart';
import '../recurring/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_loan_repository.dart';
import 'data/loan_notice_sync.dart';
import 'domain/loan.dart';
import 'domain/loan_due_alerts.dart';
import 'domain/loan_repository.dart';
import 'presentation/loan_notice_texts_l10n.dart';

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

/// Pushes loan and card notices to the hub. `RecurringRunner` calls it on
/// start/resume and whenever the open installments or the accounts change
/// (every loan create/update/delete and payment changes one of them).
@Riverpod(keepAlive: true)
LoanNoticeSync loanNoticeSync(Ref ref) => LoanNoticeSync(
  ref.watch(loanRepositoryProvider),
  ref.watch(accountRepositoryProvider),
  ref.watch(clockProvider),
  ref.watch(noticeHubProvider),
  () => L10nLoanNoticeTexts(lookupAppLocalizations(const Locale('es'))),
);

@riverpod
Stream<List<Loan>> loans(Ref ref) => ref.watch(loanRepositoryProvider).watchLoans();

@riverpod
Stream<Loan?> loan(Ref ref, String id) => ref.watch(loanRepositoryProvider).watchLoan(id);

@riverpod
Stream<List<LoanInstallment>> loanInstallments(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchInstallments(loanId);

@riverpod
Stream<List<LoanPayment>> loanPayments(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchPayments(loanId);

@riverpod
Stream<List<(Loan, LoanInstallment)>> openInstallments(Ref ref) =>
    ref.watch(loanRepositoryProvider).watchOpenInstallments();

/// Due alerts for Inicio, relative to the clock's today.
@riverpod
List<LoanDueAlert> loanDueAlerts(Ref ref) {
  final open = ref.watch(openInstallmentsProvider).value ?? const [];
  return LoanDueAlerts.select(open, ref.watch(clockProvider).now());
}
