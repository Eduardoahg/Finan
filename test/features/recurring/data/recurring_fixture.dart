import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/recurring/data/drift_recurring_repository.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';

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

/// Shared wiring for recurring repository/generator tests.
class RecurringFixture {
  RecurringFixture(DateTime now, {IdGenerator? ids}) : clock = FakeClock(now) {
    db = AppDatabase(NativeDatabase.memory());
    final gen = ids ?? IdGenerator();
    final counterparties = DriftCounterpartyRepository(db, clock, gen);
    accounts = DriftAccountRepository(db, clock, gen);
    txs = DriftTransactionRepository(db, clock, gen, counterparties);
    repo = DriftRecurringRepository(db, clock, gen, txs, counterparties);
  }

  final FakeClock clock;
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftTransactionRepository txs;
  late final DriftRecurringRepository repo;

  Future<Account> newAccount(String currency, {bool archived = false}) async {
    final saved = ok(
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
    if (archived) ok(await accounts.setArchived(saved.id, archived: true));
    return saved;
  }

  Future<void> addRate(String on, int rateE8) => db
      .into(db.exchangeRates)
      .insert(
        ExchangeRatesCompanion.insert(
          id: 'r-$on-$rateE8',
          createdAt: 1,
          updatedAt: 1,
          fromCurrency: 'USD',
          toCurrency: 'DOP',
          rateE8: rateE8,
          effectiveOn: on,
        ),
      );

  RecurringRuleDraft draft(
    String accountId, {
    String startOn = '2026-12-01',
    RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
    int amountMinor = 1000,
    RecurringMode mode = RecurringMode.autoPost,
    int? maxOccurrences,
    String? endOn,
    TransactionKind kind = TransactionKind.expense,
    String? toAccountId,
    int? toAmountMinor,
    int? noticeMinute,
  }) => RecurringRuleDraft(
    name: 'Netflix',
    kind: kind,
    accountId: accountId,
    toAccountId: toAccountId,
    amountMinor: amountMinor,
    toAmountMinor: toAmountMinor,
    schedule: RecurringSchedule(
      frequency: frequency,
      startOn: startOn,
      maxOccurrences: maxOccurrences,
      endOn: endOn,
    ),
    mode: mode,
    noticeMinute: noticeMinute,
  );

  Future<List<TransactionRow>> allTransactions() =>
      (db.select(db.transactions)..orderBy([(t) => OrderingTerm.asc(t.occurredOn)])).get();

  Future<List<RecurringPendingNoticeRow>> notices() => db.select(db.recurringPendingNotices).get();

  Future<void> close() => db.close();
}
