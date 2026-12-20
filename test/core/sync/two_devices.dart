import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/loans/data/drift_loan_repository.dart';
import 'package:finan_app/features/recurring/data/drift_recurring_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_sync_remote.dart';
import 'sync_test_helpers.dart';

T ok<T>(Result<T> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final failure) => throw TestFailure('unexpected failure: $failure'),
};

/// Device clock set by the test; stamps go through [ClockSkew] as in the app.
class DeviceClock extends Clock {
  DeviceClock(this.current, ClockSkew skew) : super(skew: skew);

  DateTime current;

  @override
  DateTime now() => current;

  @override
  int deviceUtcMs() => current.toUtc().millisecondsSinceEpoch;
}

/// One device of the account: its own database, the real repositories and the
/// real engine, all sharing one clock state.
class Device {
  Device(FakeSyncServer server, DateTime now, {Seeder seeder = const Seeder.none()})
    : db = AppDatabase(NativeDatabase.memory(), seeder: seeder),
      remote = HookRemote(server: server) {
    clock = DeviceClock(now, skew);
    final ids = IdGenerator();
    final counterparties = DriftCounterpartyRepository(db, clock, ids);
    accounts = DriftAccountRepository(db, clock, ids);
    transactions = DriftTransactionRepository(db, clock, ids, counterparties);
    loans = DriftLoanRepository(db, clock, ids, transactions, counterparties);
    recurring = DriftRecurringRepository(db, clock, ids, transactions, counterparties);
    engine = SyncEngine(
      db: db,
      remote: remote,
      userId: userId,
      nowMs: clock.deviceUtcMs,
      skew: skew,
    );
  }

  final skew = ClockSkew();
  final AppDatabase db;
  final HookRemote remote;
  late final DeviceClock clock;
  late final DriftAccountRepository accounts;
  late final DriftTransactionRepository transactions;
  late final DriftLoanRepository loans;
  late final DriftRecurringRepository recurring;
  late final SyncEngine engine;

  Future<SyncReport> sync() => engine.syncOnce();

  Future<List<LoanPaymentRow>> livePayments() => (db.select(
    db.loanPayments,
  )..where((p) => p.deletedAt.isNull() & p.kind.equals('installment'))).get();

  Future<List<TransactionRow>> liveTransactions() =>
      (db.select(db.transactions)..where((t) => t.deletedAt.isNull())).get();

  Future<Map<String, int>> balances() async => {
    for (final a in await accounts.watchAccounts().first) a.account.id: a.balanceMinor,
  };
}

/// Two devices of one account over one server, with one wall clock.
class TwoDevices {
  TwoDevices(
    this._wall, {
    Seeder seederA = const Seeder.none(),
    Seeder seederB = const Seeder.none(),
  }) {
    server = FakeSyncServer(clock: () => _wall.toUtc().millisecondsSinceEpoch);
    a = Device(server, _wall, seeder: seederA);
    b = Device(server, _wall, seeder: seederB);
  }

  DateTime _wall;
  late final FakeSyncServer server;
  late final Device a;
  late final Device b;

  void at(DateTime time) {
    _wall = time;
    a.clock.current = time;
    b.clock.current = time;
  }

  /// Cycles in both devices until nothing is left to upload.
  Future<void> settle({bool bFirst = false}) async {
    final order = bFirst ? [b, a] : [a, b];
    for (var i = 0; i < 4; i++) {
      for (final d in order) {
        expect((await d.sync()).completed, isTrue);
      }
    }
    for (final d in order) {
      expect(await d.engine.pendingCount(), 0, reason: 'everything settled');
      expect(await d.engine.rejectedCount(), 0);
    }
  }

  Future<void> close() async {
    await a.db.close();
    await b.db.close();
  }
}
