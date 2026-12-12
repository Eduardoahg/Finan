import 'package:finan_app/features/loans/domain/guarantee_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shortfall is what is left below the committed amount', () {
    expect(GuaranteeCheck.shortfall(balanceAfterMinor: 300000, committedMinor: 500000), 200000);
  });

  test('no shortfall when the balance still covers the commitment', () {
    expect(GuaranteeCheck.shortfall(balanceAfterMinor: 600000, committedMinor: 500000), 0);
    expect(GuaranteeCheck.shortfall(balanceAfterMinor: 500000, committedMinor: 500000), 0);
  });

  test('a negative balance counts the whole gap', () {
    expect(GuaranteeCheck.shortfall(balanceAfterMinor: -100, committedMinor: 500000), 500100);
  });

  test('nothing committed never warns', () {
    expect(GuaranteeCheck.shortfall(balanceAfterMinor: -100, committedMinor: 0), 0);
  });
}
