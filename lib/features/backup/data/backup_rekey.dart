import '../../../core/utils/deterministic_ids.dart';

typedef BackupTables = Map<String, List<Map<String, dynamic>>>;

/// Id rewriting of a parsed backup, before anything is written. Pure: no DB.
abstract final class BackupRekey {
  /// Columns that hold the id of another row. Every id in a backup is a
  /// globally unique UUID, so one map serves all of them.
  static const _referenceKeys = [
    'parentId',
    'defaultPayerId',
    'defaultAccountId',
    'defaultCategoryId',
    'accountId',
    'toAccountId',
    'categoryId',
    'incomeSourceId',
    'counterpartyId',
    'recurringRuleId',
    'loanId',
    'onlinePurchaseId',
    'transactionId',
    'tagId',
    'paymentAccountId',
    'cardAccountId',
    'disbursementAccountId',
    'installmentId',
    'principalTxId',
    'interestTxId',
    'feeTxId',
    'insuranceTxId',
    'courierId',
    'productLoanId',
    'payoutAccountId',
    'goalId',
  ];

  /// Whether any row carries a `userId` other than [currentUserId], i.e. the
  /// file was exported by another account.
  static bool isForeign(BackupTables tables, String currentUserId) => tables.values.any(
    (rows) => rows.any((r) => r['userId'] is String && r['userId'] != currentUserId),
  );

  /// Whether no row says who owns it: the file was made without an account.
  static bool isUnowned(BackupTables tables) =>
      tables.values.every((rows) => rows.every((r) => r['userId'] is! String));

  /// Gives every row (but the settings row) a new id and rewrites every
  /// reference to it. The new ids derive from [userId] and the old ones, so
  /// importing the same file again finds the rows of the first time.
  /// Installments and rule occurrences get their deterministic ids from the
  /// new parents.
  static void rekey(BackupTables tables, String userId) {
    final map = <String, String>{};
    for (final entry in tables.entries) {
      if (entry.key == 'userSettings') continue;
      for (final row in entry.value) {
        final id = row['id'] as String;
        map[id] = DeterministicIds.imported(userId, id);
      }
    }
    // Occurrences first need their rule's new id: they are not random.
    final used = {...map.values};
    for (final tx in tables['transactions'] ?? const <Map<String, dynamic>>[]) {
      final rule = tx['recurringRuleId'];
      final due = tx['recurringDueOn'];
      if (rule is! String || due is! String) continue;
      final id = DeterministicIds.occurrence(map[rule] ?? rule, due);
      if (used.add(id)) map[tx['id'] as String] = id;
    }
    for (final entry in tables.entries) {
      if (entry.key == 'userSettings') continue;
      for (final row in entry.value) {
        row['id'] = map[row['id']];
        for (final key in _referenceKeys) {
          final value = row[key];
          if (value is String && map.containsKey(value)) row[key] = map[value];
        }
      }
    }
  }

  /// Installments always have the id of their `(loanId, seq)`. Rows of an
  /// older file get it too, and a pair repeated in the file keeps one row
  /// (the live one, else the newest); payments follow the new ids.
  static void normaliseInstallments(BackupTables tables) {
    final rows = tables['loanInstallments']!;
    final idMap = <String, String>{};
    final kept = <String, Map<String, dynamic>>{};
    final loose = <Map<String, dynamic>>[];
    for (final row in rows) {
      final loanId = row['loanId'];
      final seq = row['seq'];
      if (loanId is! String || seq is! int) {
        loose.add(row); // Rejected later by the row parser.
        continue;
      }
      final key = '$loanId:$seq';
      final current = kept[key];
      if (current == null || _better(row, current)) kept[key] = row;
      idMap[row['id'] as String] = DeterministicIds.installment(loanId, seq);
    }
    for (final row in kept.values) {
      row['id'] = DeterministicIds.installment(row['loanId'] as String, row['seq'] as int);
    }
    tables['loanInstallments'] = [...kept.values, ...loose];
    for (final p in tables['loanPayments']!) {
      final ref = p['installmentId'];
      if (ref is String && idMap.containsKey(ref)) p['installmentId'] = idMap[ref];
    }
  }

  static bool _better(Map<String, dynamic> a, Map<String, dynamic> b) {
    final aLive = a['deletedAt'] == null;
    final bLive = b['deletedAt'] == null;
    if (aLive != bLive) return aLive;
    return (a['updatedAt'] as int) > (b['updatedAt'] as int);
  }
}
