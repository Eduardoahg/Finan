import 'package:freezed_annotation/freezed_annotation.dart';

part 'online_purchase.freezed.dart';

enum PurchaseStatus { ordered, received, cancelled }

/// Role of a transaction linked to an online purchase.
enum PurchaseRole { product, courier, taxes }

/// A transaction linked to a purchase; [baseAmountMinor] is in the base
/// currency (the transaction's own stored conversion).
typedef PurchasePart = ({PurchaseRole role, String transactionId, int baseAmountMinor});

/// Online purchase: the stored customs + courier estimate (all `est*`
/// amounts in [baseCurrency]) and the real expenses linked to it.
@freezed
abstract class OnlinePurchase with _$OnlinePurchase {
  const OnlinePurchase._();

  const factory OnlinePurchase({
    required String id,
    required String name,
    required PurchaseStatus status,

    /// Local date `YYYY-MM-DD`.
    required String orderedOn,
    String? courierId,
    required String baseCurrency,
    required int priceUsdMinor,
    required int shippingUsdMinor,
    required int weightTenthsLb,
    required int dutyBp,
    required int itbisBp,
    required int thresholdUsdMinor,

    /// USD → base rate used by the estimate, scaled 1e8.
    required int fxRateE8,
    required int estProductMinor,
    required int estCourierMinor,
    required int estTaxesMinor,
    required int estTotalMinor,

    /// Card installment plan that paid the product, if any.
    String? productLoanId,

    /// Principal of [productLoanId] in the base currency (null without a
    /// live plan).
    int? productLoanBaseMinor,
    String? note,
    @Default(<PurchasePart>[]) List<PurchasePart> parts,
  }) = _OnlinePurchase;

  PurchasePart? partOf(PurchaseRole role) {
    for (final p in parts) {
      if (p.role == role) return p;
    }
    return null;
  }

  /// The real product amount is known: a linked expense or a live card plan
  /// (a deleted plan, or one without a rate, leaves it unknown).
  bool get hasRealProduct => partOf(PurchaseRole.product) != null || productLoanBaseMinor != null;

  /// Linked product expense, else the linked card plan's principal, else 0.
  int get realProductMinor =>
      partOf(PurchaseRole.product)?.baseAmountMinor ?? productLoanBaseMinor ?? 0;

  int get realCourierMinor => partOf(PurchaseRole.courier)?.baseAmountMinor ?? 0;

  int get realTaxesMinor => partOf(PurchaseRole.taxes)?.baseAmountMinor ?? 0;

  int get realTotalMinor => realProductMinor + realCourierMinor + realTaxesMinor;

  /// Real minus estimate (positive = paid more than estimated).
  int get differenceMinor => realTotalMinor - estTotalMinor;
}
