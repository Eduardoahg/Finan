import 'dart:ui' show Locale;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/id_generator.dart';
import '../../l10n/app_localizations.dart';
import '../accounts/providers.dart';
import '../cards/providers.dart';
import '../counterparties/providers.dart';
import '../recurring/providers.dart';
import '../settings/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_loan_repository.dart';
import 'data/loan_notice_sync.dart';
import 'domain/loan.dart';
import 'domain/loan_due_alerts.dart';
import 'domain/loan_repository.dart';
import 'domain/loan_terms_extra.dart';
import 'domain/payment_split.dart';
import 'presentation/loan_notice_texts_l10n.dart';
import 'presentation/loan_payment_context.dart';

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
  ref.watch(cardRepositoryProvider),
  ref.watch(clockProvider),
  ref.watch(noticeHubProvider),
  () => L10nLoanNoticeTexts(lookupAppLocalizations(const Locale('es'))),
);

@riverpod
Stream<List<Loan>> loans(Ref ref) => ref.watch(loanRepositoryProvider).watchLoans();

@riverpod
Stream<Loan?> loan(Ref ref, String id) => ref.watch(loanRepositoryProvider).watchLoan(id);

/// Card plans (any status) collected by the card [cardAccountId]; they only
/// show inside that card, never in the Loans list.
@riverpod
Stream<List<Loan>> cardPlans(Ref ref, String cardAccountId) =>
    ref.watch(loanRepositoryProvider).watchCardPlans(cardAccountId);

@riverpod
Stream<List<LoanInstallment>> loanInstallments(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchInstallments(loanId);

@riverpod
Stream<List<LoanPayment>> loanPayments(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchPayments(loanId);

@riverpod
Stream<List<(Loan, LoanInstallment)>> openInstallments(Ref ref) =>
    ref.watch(loanRepositoryProvider).watchOpenInstallments();

/// Σ parts of the installment payments of every loan, by installment id.
@riverpod
Stream<Map<String, SplitParts>> recordedInstallmentParts(Ref ref) =>
    ref.watch(loanRepositoryProvider).watchRecordedParts();

/// Due alerts for Inicio, relative to the clock's today.
@riverpod
List<LoanDueAlert> loanDueAlerts(Ref ref) {
  final open = ref.watch(openInstallmentsProvider).value ?? const [];
  final recorded = ref.watch(recordedInstallmentPartsProvider).value ?? const {};
  return LoanDueAlerts.select(open, ref.watch(clockProvider).now(), recorded: recorded);
}

/// Data of the payment sheets; null while loading or without payment account.
@riverpod
LoanPaymentContext? loanPaymentContext(Ref ref, String loanId) {
  final loan = ref.watch(loanProvider(loanId)).value;
  final accountId = loan?.paymentAccountId;
  if (loan == null || accountId == null) return null;
  final installments = ref.watch(loanInstallmentsProvider(loanId)).value;
  final payments = ref.watch(loanPaymentsProvider(loanId)).value;
  final account = ref.watch(accountProvider(accountId)).value?.account;
  final base = ref.watch(appSettingsProvider).value?.baseCurrency;
  final rateChanges = ref.watch(loanRateChangesProvider(loanId)).value;
  if (installments == null ||
      payments == null ||
      account == null ||
      base == null ||
      rateChanges == null) {
    return null;
  }
  return LoanPaymentContext(
    loan: loan,
    installments: installments,
    payments: payments,
    account: account,
    baseCurrency: base,
    today: LocalDates.format(ref.watch(clockProvider).now()),
    rateChanges: rateChanges,
  );
}

/// Σ live guarantees of active loans, by savings account id (account currency).
@riverpod
Stream<Map<String, int>> committedByAccount(Ref ref) =>
    ref.watch(loanRepositoryProvider).watchCommittedByAccount();

@riverpod
Stream<List<LoanRateChange>> loanRateChanges(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchRateChanges(loanId);

/// Late fees already charged per installment id, so a new proposal only asks
/// for what is not charged yet.
@riverpod
Stream<Map<String, int>> chargedLateFees(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchChargedLateFees(loanId);

@riverpod
Stream<List<LoanInsurance>> loanInsurances(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchInsurances(loanId);

@riverpod
Stream<List<LoanGuarantee>> loanGuarantees(Ref ref, String loanId) =>
    ref.watch(loanRepositoryProvider).watchGuarantees(loanId);

/// Names of the active loans that pledge [accountId], for its detail page.
@riverpod
List<String> guaranteeLoanNames(Ref ref, String accountId) {
  final loans = ref.watch(loansProvider).value ?? const <Loan>[];
  return [
    for (final loan in loans)
      if (loan.status == LoanStatus.active &&
          (ref.watch(loanGuaranteesProvider(loan.id)).value ?? const <LoanGuarantee>[]).any(
            (g) => g.accountId == accountId,
          ))
        loan.name,
  ];
}
