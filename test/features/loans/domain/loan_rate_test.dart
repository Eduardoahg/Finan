import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_rate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly', () {
    expect(LoanRate.toAnnualBp(150, LoanFrequency.monthly, null), 1800);
    expect(LoanRate.toPeriodBp(1800, LoanFrequency.monthly, null), 150);
  });

  test('biweekly and weekly', () {
    expect(LoanRate.toAnnualBp(1000, LoanFrequency.biweekly, null), 26000);
    expect(LoanRate.toAnnualBp(2000, LoanFrequency.weekly, null), 104000);
  });

  test('custom 10 days is exact only when divisible', () {
    expect(LoanRate.toAnnualBp(100, LoanFrequency.custom, 10), 3650);
    expect(LoanRate.toAnnualBp(33, LoanFrequency.custom, 10), isNull);
    expect(LoanRate.toPeriodBp(3650, LoanFrequency.custom, 10), 100);
    expect(LoanRate.toPeriodBp(3651, LoanFrequency.custom, 10), isNull);
  });

  test('custom 1 day', () {
    expect(LoanRate.toAnnualBp(300, LoanFrequency.custom, 1), 109500);
  });

  test('custom without a valid interval returns null', () {
    expect(LoanRate.toAnnualBp(100, LoanFrequency.custom, null), isNull);
    expect(LoanRate.toPeriodBp(100, LoanFrequency.custom, 0), isNull);
  });
}
