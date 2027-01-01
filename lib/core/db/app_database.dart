import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../logging/app_logger.dart';
import '../sync/sync_meta_keys.dart';
import '../utils/clock.dart';
import '../utils/deterministic_ids.dart';
import 'app_database.steps.dart';
import 'seed.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    UserSettings,
    Accounts,
    Categories,
    Counterparties,
    IncomeSources,
    Tags,
    Transactions,
    TransactionTags,
    ExchangeRates,
    AppMeta,
    SyncCursors,
    RecurringRules,
    RecurringPendingNotices,
    Loans,
    LoanInstallments,
    LoanPayments,
    LoanRateChanges,
    LoanInsurances,
    LoanGuarantees,
    SavingsProfiles,
    SavingsRates,
    SavingsGoals,
    GoalContributions,
    Couriers,
    OnlinePurchases,
    CardStatementNotes,
    PendingItems,
    ProcessedMessages,
  ],
  include: {'indexes.drift'},
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {Seeder? seeder}) : _seeder = seeder ?? const Seeder();

  /// Opens the on-device database for the current platform:
  /// native SQLite on Android/Windows, sqlite3 WASM (OPFS/IndexedDB) on Web.
  factory AppDatabase.open({String name = 'finan', Seeder? seeder}) => AppDatabase(
    driftDatabase(
      name: name,
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      web: DriftWebOptions(
        // Same files as `browser_database.dart`.
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
        onResult: (result) {
          if (result.missingFeatures.isNotEmpty) {
            AppLogger.info(
              'Web DB using ${result.chosenImplementation}; '
              'missing: ${result.missingFeatures}',
            );
          }
        },
      ),
    ),
    seeder: seeder,
  );

  final Seeder _seeder;

  /// Stamp state to restore from `app_meta` when the database opens (skew
  /// and high-water mark, see [ClockSkew]). Set it right after construction:
  /// every statement waits for the open, so no write runs before it.
  ClockSkew? clockState;

  /// Loads the saved skew and stamp high-water mark into [state]. A skew
  /// measured meanwhile is kept; the high-water mark only grows.
  Future<void> restoreClockState(ClockSkew state) async {
    final rows =
        await (select(appMeta)..where(
              (m) => m.key.isIn(const [SyncMetaKeys.clockSkewMs, SyncMetaKeys.stampHighWaterMs]),
            ))
            .get();
    final values = {for (final r in rows) r.key: int.tryParse(r.value)};
    state.restore(
      skewMs: values[SyncMetaKeys.clockSkewMs],
      highWaterMs: values[SyncMetaKeys.stampHighWaterMs],
    );
  }

  /// v7: installments get deterministic ids so two devices that generate the
  /// same schedule write the same rows. Re-keys every installment (and the
  /// `loan_payments.installment_id` that points to it) and marks it pending
  /// upload. Foreign keys are off during migrations, so the ids can change in
  /// place.
  ///
  /// One transaction: a payment never points to an id its installment no
  /// longer has, and a migration cut off here starts over from the old ids.
  /// (No released build ran this step without it, so no half-done database
  /// exists to repair.)
  Future<void> _rekeyInstallments() => transaction(() async {
    // Raw SQL with explicit columns and bound variables, so this step does not
    // depend on columns that later schema versions add to these tables.
    final rows = await customSelect(
      'SELECT id, loan_id, seq FROM loan_installments '
      'ORDER BY loan_id, seq, (deleted_at IS NOT NULL), id',
    ).get();
    final taken = <String>{};
    for (final row in rows) {
      final oldId = row.read<String>('id');
      var newId = DeterministicIds.installment(row.read<String>('loan_id'), row.read<int>('seq'));
      if (!taken.add(newId)) {
        // Another row of the same loan and seq already took the plain id.
        newId = DeterministicIds.retiredInstallment(oldId);
        taken.add(newId);
      }
      await customUpdate(
        'UPDATE loan_installments SET id = ?, sync_state = 1 WHERE id = ?',
        variables: [Variable<String>(newId), Variable<String>(oldId)],
        updates: {},
      );
      await customUpdate(
        'UPDATE loan_payments SET installment_id = ?, sync_state = 1 WHERE installment_id = ?',
        variables: [Variable<String>(newId), Variable<String>(oldId)],
        updates: {},
      );
    }
  });

  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.recurringRules);
        await m.createTable(schema.recurringPendingNotices);
        await m.addColumn(schema.transactions, schema.transactions.recurringDueOn);
        await m.createIndex(schema.idxTxRecurringOccurrence);
        await m.createIndex(schema.idxRulesDue);
      },
      from2To3: (m, schema) async {
        await m.createTable(schema.loans);
        await m.createTable(schema.loanInstallments);
        await m.createTable(schema.loanPayments);
        await m.createIndex(schema.idxLoansStatus);
        await m.createIndex(schema.idxInstallmentSeq);
        await m.createIndex(schema.idxInstallmentDue);
        await m.createIndex(schema.idxLoanPaymentsLoan);
        await m.createIndex(schema.idxTxLoan);
      },
      from3To4: (m, schema) async {
        await m.createTable(schema.savingsProfiles);
        await m.createTable(schema.savingsRates);
        await m.createTable(schema.savingsGoals);
        await m.createTable(schema.goalContributions);
        await m.createIndex(schema.idxGoalsAccount);
        await m.createIndex(schema.idxGoalContributionsGoal);
        await m.createIndex(schema.idxSavingsProfileAccount);
        await m.createIndex(schema.idxSavingsRateDay);
        await m.createIndex(schema.idxGoalContributionTx);
        await m.createIndex(schema.idxGoalContributionsTx);

        // v3 left transactions.loan_id without a foreign key. Clear dangling
        // references first so the rebuilt table (which now has the FK) is valid.
        final orphans = await customUpdate(
          'UPDATE transactions SET loan_id = NULL '
          'WHERE loan_id IS NOT NULL AND loan_id NOT IN (SELECT id FROM loans)',
          updates: {},
        );
        if (orphans > 0) {
          AppLogger.info('Migration v4: cleared $orphans orphan loan_id reference(s)');
        }
        // Foreign keys are off during migrations (checked once at the end), so
        // the rebuild keeps every row; indexes are recreated by alterTable.
        await m.alterTable(TableMigration(schema.transactions));
      },
      from4To5: (m, schema) async {
        // Foreign keys are off during migrations (checked once at the end), so
        // the rebuilds keep every row; indexes are recreated by alterTable.
        await m.alterTable(
          TableMigration(
            schema.loans,
            newColumns: [
              schema.loans.rateEntry,
              schema.loans.closingCostMinor,
              schema.loans.lateFeeKind,
              schema.loans.lateFeeBp,
              schema.loans.lateFeeMinor,
              schema.loans.lateGraceDays,
              schema.loans.prepayPenaltyBp,
              schema.loans.prepayPenaltyMonths,
              schema.loans.collateralKind,
              schema.loans.collateralNote,
            ],
          ),
        );
        await m.alterTable(
          TableMigration(
            schema.loanPayments,
            newColumns: [schema.loanPayments.insuranceMinor, schema.loanPayments.insuranceTxId],
          ),
        );
        await m.addColumn(schema.loanInstallments, schema.loanInstallments.insuranceMinor);
        await m.createTable(schema.loanRateChanges);
        await m.createTable(schema.loanInsurances);
        await m.createTable(schema.loanGuarantees);
        await m.createIndex(schema.idxLoanRateChangeDay);
        await m.createIndex(schema.idxLoanInsurancesLoan);
        await m.createIndex(schema.idxLoanGuaranteeAccount);
        await m.createIndex(schema.idxLoanGuaranteesAccount);
      },
      from5To6: (m, schema) async {
        // Foreign keys are off during migrations (checked once at the end), so
        // the rebuilds keep every row; indexes are recreated by alterTable.
        await m.createTable(schema.couriers);
        await m.createTable(schema.onlinePurchases);
        await m.createTable(schema.cardStatementNotes);
        await m.alterTable(
          TableMigration(
            schema.loans,
            newColumns: [
              schema.loans.cardAccountId,
              schema.loans.cardPlanKind,
              schema.loans.disbursementAccountId,
            ],
          ),
        );
        await m.alterTable(
          TableMigration(
            schema.transactions,
            newColumns: [schema.transactions.onlinePurchaseId, schema.transactions.purchaseRole],
          ),
        );
        await m.addColumn(schema.loanInstallments, schema.loanInstallments.autoPostSkipped);
        await m.addColumn(schema.userSettings, schema.userSettings.customsThresholdMinor);
        await m.addColumn(schema.userSettings, schema.userSettings.customsItbisBp);
        await m.addColumn(schema.userSettings, schema.userSettings.customsDutyBp);
        await m.createIndex(schema.idxTxPurchaseRole);
        await m.createIndex(schema.idxCardStatementNote);
      },
      from6To7: (m, schema) async {
        await m.createTable(schema.syncCursors);
        await _rekeyInstallments();
      },
      from7To8: (m, schema) async {
        await m.createTable(schema.pendingItems);
        await m.createTable(schema.processedMessages);
        await m.createIndex(schema.idxPendingStatusCreated);
        await m.createIndex(schema.idxPendingSourceRef);
      },
      from8To9: (m, schema) async {
        // Widens the source CHECK and adds raw_text / source_label. The rebuild
        // recreates the table's indexes (verified by the migration test).
        await m.alterTable(
          TableMigration(
            schema.pendingItems,
            newColumns: [schema.pendingItems.rawText, schema.pendingItems.sourceLabel],
          ),
        );
      },
      from9To10: (m, schema) async {
        await m.addColumn(schema.recurringRules, schema.recurringRules.noticeMinute);
        // Pull the rules again: a notice time set on another device while this
        // one lacked the column was dropped, and the cursor is already past it.
        await customUpdate(
          "DELETE FROM sync_cursors WHERE table_name = 'recurring_rules'",
          updates: {},
        );
      },
      from10To11: (m, schema) async {
        await m.addColumn(schema.userSettings, schema.userSettings.appearance);
        // Same reason as in v10: pull the settings again.
        await customUpdate(
          "DELETE FROM sync_cursors WHERE table_name = 'user_settings'",
          updates: {},
        );
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (clockState case final state?) await restoreClockState(state);
      // Seed when no settings row exists (not only on creation): a database
      // first opened with Seeder.none() (e.g. Web hasData) or wiped by a
      // Web delete keeps its schema but must still be seeded by the next
      // real open.
      // Never while migrating: an upgraded database keeps what it has.
      if (_seeder.seeds && !details.hadUpgrade) {
        final hasSettings = await (select(userSettings)..limit(1)).get();
        if (hasSettings.isEmpty) await _seeder.seed(this);
      }
    },
  );
}
