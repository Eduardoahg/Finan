import 'package:uuid/uuid.dart';

/// Finan's fixed UUID v5 namespace. Never change it: ids already written to
/// devices and to the server were derived from it.
const String _finanNamespace = '6f1c3a52-8d4e-5b7a-9c20-4e8f1a7d3b65';

const Uuid _uuid = Uuid();

/// Ids for rows that are born from a rule, so two devices that generate the
/// same row produce the same `id` and the normal last-write-wins applies
/// (ARCHITECTURE §6.2).
abstract final class DeterministicIds {
  /// Loan installment `seq` of [loanId].
  static String installment(String loanId, int seq) =>
      _uuid.v5(_finanNamespace, 'installment:$loanId:$seq');

  /// Recurring-rule occurrence of [ruleId] due on [dueOn] (`YYYY-MM-DD`).
  static String occurrence(String ruleId, String dueOn) =>
      _uuid.v5(_finanNamespace, 'occurrence:$ruleId:$dueOn');

  /// The single `user_settings` row of [userId].
  static String userSettings(String userId) => _uuid.v5(_finanNamespace, 'user_settings:$userId');

  /// New id for a deleted installment whose `seq` collides with a live one
  /// during the v6 -> v7 migration.
  static String retiredInstallment(String oldId) =>
      _uuid.v5(_finanNamespace, 'installment-retired:$oldId');
}
