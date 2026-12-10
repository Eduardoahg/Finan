import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../logging/app_logger.dart';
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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {Seeder? seeder}) : _seeder = seeder ?? const Seeder();

  /// Opens the on-device database for the current platform:
  /// native SQLite on Android/Windows, sqlite3 WASM (OPFS/IndexedDB) on Web.
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'finan',
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      web: DriftWebOptions(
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
  );

  final Seeder _seeder;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.wasCreated) {
        await _seeder.seed(this);
      }
    },
  );
}
