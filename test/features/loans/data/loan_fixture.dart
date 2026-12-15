import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/loans/data/drift_loan_repository.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';

/// Clock whose "now" is set by the test.
class FakeClock extends Clock {
  FakeClock(this.current);
  DateTime current;

  @override
  DateTime now() => current;

  @override
  int nowUtcMs() => current.toUtc().millisecondsSinceEpoch;
}

T ok<T>(Result<T> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Expected Ok: ${failure.message}'),
};

/// Shared wiring for loan repository tests.
class LoanFixture {
  LoanFixture(DateTime now, {IdGenerator? ids}) : clock = FakeClock(now) {
    db = AppDatabase(NativeDatabase.memory());
    final gen = ids ?? IdGenerator();
    final counterparties = DriftCounterpartyRepository(db, clock, gen);
    accounts = DriftAccountRepository(db, clock, gen);
    txs = DriftTransactionRepository(db, clock, gen, counterparties);
    repo = DriftLoanRepository(db, clock, gen, txs, counterparties);
  }

  final FakeClock clock;
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftTransactionRepository txs;
  late final DriftLoanRepository repo;

  Future<Account> newAccount(String currency) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: 'Cuenta $currency',
        type: AccountType.checking,
        currencyCode: currency,
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  Future<void> addRate(String on, int rateE8, {String from = 'USD'}) => db
      .into(db.exchangeRates)
      .insert(
        ExchangeRatesCompanion.insert(
          id: 'r-$from-$on-$rateE8',
          createdAt: 1,
          updatedAt: 1,
          fromCurrency: from,
          toCurrency: 'DOP',
          rateE8: rateE8,
          effectiveOn: on,
        ),
      );

  LoanDraft draft({
    String? paymentAccountId,
    LoanDirection direction = LoanDirection.payable,
    String currency = 'DOP',
    int principal = 120000,
    int rateBp = 1200,
    InterestMethod method = InterestMethod.french,
    int? termCount = 12,
    String startOn = '2026-12-01',
    bool disbursement = false,
    int? disbursementAmount,
    int alreadyPaid = 0,
    String name = 'Préstamo',
    String? counterparty,
  }) => LoanDraft(
    name: name,
    direction: direction,
    counterpartyName: counterparty,
    currencyCode: currency,
    principalMinor: principal,
    interestRateBp: rateBp,
    interestMethod: method,
    termCount: termCount,
    frequency: LoanFrequency.monthly,
    startOn: startOn,
    paymentAccountId: paymentAccountId,
    recordDisbursement: disbursement,
    disbursementAccountAmountMinor: disbursementAmount,
    alreadyPaidCount: alreadyPaid,
  );

  Future<List<TransactionRow>> allTransactions() => db.select(db.transactions).get();

  Future<AccountRow> accountRow(String id) =>
      (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingle();

  Future<List<LoanInstallmentRow>> installments(String loanId) =>
      (db.select(db.loanInstallments)
            ..where((i) => i.loanId.equals(loanId))
            ..orderBy([(i) => OrderingTerm.asc(i.seq)]))
          .get();

  Future<void> addPayment(String loanId, String kind) => db
      .into(db.loanPayments)
      .insert(
        LoanPaymentsCompanion.insert(
          id: 'pay-$loanId-$kind',
          createdAt: 1,
          updatedAt: 1,
          loanId: loanId,
          paidOn: '2026-12-02',
          kind: kind,
        ),
      );

  Future<void> close() => db.close();
}
