import '../../../core/result/result.dart';
import 'card_cycle.dart';

abstract interface class CardRepository {
  /// Cycle of one credit card; null when it is not a live credit card or has
  /// no statement day.
  Stream<CardCycleView?> watchCycle(String accountId);

  /// Cycles of every live credit card with a statement day, by account id.
  Stream<Map<String, CardCycleView>> watchCycles();

  /// Notes the minimum payment of the statement cut on [statementOn]
  /// (`YYYY-MM-DD`); null removes it (soft delete).
  Future<Result<void>> setMinPayment(String accountId, String statementOn, int? minPaymentMinor);

  /// Finds or creates the "Intereses y cargos de tarjeta" expense category
  /// (idempotent) and returns its id.
  Future<Result<String>> ensureChargesCategory();
}
