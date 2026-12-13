import '../../../core/result/result.dart';
import 'customs_estimate.dart';
import 'online_purchase.dart';

/// Where the real product cost comes from when a purchase is received.
sealed class ProductSource {
  const ProductSource();
}

/// A new expense written when the purchase is received. The currency is the
/// account's; [fxRateE8] (account currency → base) is required when it is not
/// the base currency and no rate on/before [occurredOn] is known.
final class NewExpense extends ProductSource {
  const NewExpense({
    required this.accountId,
    required this.amountMinor,
    required this.occurredOn,
    this.categoryId,
    this.fxRateE8,
  });

  final String accountId;
  final int amountMinor;

  /// Local date `YYYY-MM-DD`.
  final String occurredOn;

  /// Courier and taxes default to the "Impuestos y aduana" category.
  final String? categoryId;
  final int? fxRateE8;
}

/// Links an existing ordinary expense (not a loan's, not linked to another
/// purchase) without changing its amount or category.
final class LinkExpense extends ProductSource {
  const LinkExpense(this.transactionId);
  final String transactionId;
}

/// Links an `installmentPurchase` card plan; creates no transaction.
final class LinkCardPlan extends ProductSource {
  const LinkCardPlan(this.loanId);
  final String loanId;
}

/// Real parts recorded when a purchase arrives. A null part is not recorded.
final class ReceiveDraft {
  const ReceiveDraft({this.product, this.courier, this.taxes});

  final ProductSource? product;
  final NewExpense? courier;
  final NewExpense? taxes;
}

abstract interface class OnlinePurchaseRepository {
  /// Live purchases: ordered first, then by `orderedOn` descending.
  Stream<List<OnlinePurchase>> watchAll();

  Stream<OnlinePurchase?> watch(String id);

  Future<Result<String>> createFromEstimate({
    required String name,
    required CustomsInput input,
    required CustomsEstimate estimate,
    String? courierId,
    required String orderedOn,
  });

  /// Creates or links the real parts in one DB transaction and marks the
  /// purchase as received. Only `ordered` purchases can be received.
  Future<Result<void>> receive(String id, {required ReceiveDraft d});

  Future<Result<void>> cancel(String id);

  /// Logical delete; clears the links but keeps the expenses.
  Future<Result<void>> delete(String id);
}
