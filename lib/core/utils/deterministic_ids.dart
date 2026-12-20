import 'package:uuid/uuid.dart';

/// Finan's fixed UUID v5 namespace. Never change it: ids already written to
/// devices and to the server were derived from it.
const String _finanNamespace = '6f1c3a52-8d4e-5b7a-9c20-4e8f1a7d3b65';

const Uuid _uuid = Uuid();

/// Parts of an installment payment that are a transaction each. The names are
/// part of the ids: never rename them.
enum InstallmentPart { principal, interest, insurance, fee }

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

  /// Payment the app posts by itself for card plan installment
  /// [installmentId]. [n] counts the earlier ones that the user undid before
  /// editing the plan, which makes the app post it again.
  static String installmentPayment(String installmentId, [int n = 0]) =>
      _uuid.v5(_finanNamespace, 'installment-payment:$installmentId${n == 0 ? '' : ':$n'}');

  /// Transaction of [installmentPayment] for one [part] of it.
  static String installmentPaymentTx(String installmentId, InstallmentPart part, [int n = 0]) =>
      _uuid.v5(
        _finanNamespace,
        'installment-payment:$installmentId:${part.name}${n == 0 ? '' : ':$n'}',
      );

  /// Row [id] of a backup that belongs to nobody or to someone else,
  /// imported into account [userId].
  static String imported(String userId, String id) =>
      _uuid.v5(_finanNamespace, 'imported:$userId:$id');

  /// Category the app creates by itself: [scope] names the account, [path]
  /// is its kind and names from the root, [n] counts the earlier ones that
  /// the user renamed or deleted.
  static String category(String scope, List<String> path, [int n = 0]) =>
      _uuid.v5(_finanNamespace, 'category:$scope:${path.join('/')}${n == 0 ? '' : ':$n'}');

  /// The single `user_settings` row of [userId].
  static String userSettings(String userId) => _uuid.v5(_finanNamespace, 'user_settings:$userId');

  /// New id for a deleted installment whose `seq` collides with a live one
  /// during the v6 -> v7 migration.
  static String retiredInstallment(String oldId) =>
      _uuid.v5(_finanNamespace, 'installment-retired:$oldId');
}
