import 'package:finan_app/features/purchases/domain/online_purchase.dart';
import 'package:flutter_test/flutter_test.dart';

OnlinePurchase _purchase({String? loanId, int? loanBase, List<PurchasePart> parts = const []}) =>
    OnlinePurchase(
      id: 'p',
      name: 'Audífonos',
      status: PurchaseStatus.received,
      orderedOn: '2026-12-01',
      baseCurrency: 'DOP',
      priceUsdMinor: 10000,
      shippingUsdMinor: 0,
      weightTenthsLb: 10,
      dutyBp: 0,
      itbisBp: 0,
      thresholdUsdMinor: 20000,
      fxRateE8: 6000000000,
      estProductMinor: 600000,
      estCourierMinor: 0,
      estTaxesMinor: 0,
      estTotalMinor: 600000,
      productLoanId: loanId,
      productLoanBaseMinor: loanBase,
      parts: parts,
    );

void main() {
  test('real product is known from a linked expense or a live card plan', () {
    expect(_purchase().hasRealProduct, isFalse);
    expect(
      _purchase(parts: const [(role: PurchaseRole.product, transactionId: 't', baseAmountMinor: 1)])
          .hasRealProduct,
      isTrue,
    );
    expect(_purchase(loanId: 'l', loanBase: 600000).hasRealProduct, isTrue);
  });

  test('a deleted linked card plan leaves the real product unknown, not 0', () {
    expect(_purchase(loanId: 'l').hasRealProduct, isFalse);
  });
}
