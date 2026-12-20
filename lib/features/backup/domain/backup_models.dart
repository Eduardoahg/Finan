/// Identifier written in every JSON backup.
const String kBackupFormat = 'finan-backup';

/// Version of the backup layout. Bump when tables or columns change.
const int kBackupSchemaVersion = 6;

/// Largest backup or CSV file the app will read (bytes).
const int kMaxImportBytes = 20 * 1024 * 1024;

/// Largest encrypted backup the app will read: base64 adds a third.
const int kMaxEncryptedBackupBytes = 28 * 1024 * 1024;

/// Counts for one table after (or before, in a dry run) an import.
class TableImportCounts {
  int inserted = 0;
  int updated = 0;
  int skipped = 0;

  int get total => inserted + updated + skipped;
}

enum ImportMode {
  /// The device had no data: the backup replaces the defaults exactly.
  restore,

  /// The device has data: rows are merged by id, newest edit wins.
  merge,
}

/// What an import did (or would do, for a dry run).
class ImportSummary {
  ImportSummary(this.mode);

  final ImportMode mode;
  final Map<String, TableImportCounts> tables = {};

  /// Local rows of loans whose backup version wins (R30), which the import
  /// replaces: live payments and loan-linked movements, by loan id (R32).
  final Map<String, ({int payments, int transactions})> replacedLoans = {};

  TableImportCounts table(String name) => tables.putIfAbsent(name, TableImportCounts.new);

  int get replacedLoanPayments => replacedLoans.values.fold(0, (sum, r) => sum + r.payments);
  int get replacedLoanTransactions =>
      replacedLoans.values.fold(0, (sum, r) => sum + r.transactions);

  int get inserted => tables.values.fold(0, (sum, t) => sum + t.inserted);
  int get updated => tables.values.fold(0, (sum, t) => sum + t.updated);
  int get skipped => tables.values.fold(0, (sum, t) => sum + t.skipped);
}

/// Spanish labels for backup table names.
const Map<String, String> kBackupTableLabels = {
  'userSettings': 'Preferencias',
  'accounts': 'Cuentas',
  'categories': 'Categorías',
  'counterparties': 'Comercios y pagadores',
  'incomeSources': 'Fuentes de ingreso',
  'tags': 'Etiquetas',
  'exchangeRates': 'Tasas de cambio',
  'transactions': 'Movimientos',
  'transactionTags': 'Etiquetas de movimientos',
  'savingsProfiles': 'Rendimiento de cuentas',
  'savingsRates': 'Tasas de ahorro',
  'savingsGoals': 'Metas',
  'goalContributions': 'Aportes a metas',
  'couriers': 'Casilleros',
  'onlinePurchases': 'Compras en línea',
  'cardStatementNotes': 'Notas de estados de cuenta',
};
