import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_validator.dart';
import 'package:finan_app/features/transactions/domain/transaction_validator.dart';
import 'package:flutter_test/flutter_test.dart';

const _accounts = <String, AccountFacts>{
  'dop': (currencyCode: 'DOP', isArchived: false),
  'usd': (currencyCode: 'USD', isArchived: false),
  'old': (currencyCode: 'DOP', isArchived: true),
};

LoanDraft _draft({
  String name = 'Préstamo',
  String currencyCode = 'DOP',
  int principalMinor = 100000,
  int interestRateBp = 1200,
  InterestMethod method = InterestMethod.french,
  int? termCount = 12,
  LoanFrequency frequency = LoanFrequency.monthly,
  int? intervalDays,
  String startOn = '2026-01-01',
  String? firstDueOn,
  String? paymentAccountId,
  bool recordDisbursement = false,
  int? disbursementAmount,
  int alreadyPaidCount = 0,
}) => LoanDraft(
  name: name,
  direction: LoanDirection.payable,
  currencyCode: currencyCode,
  principalMinor: principalMinor,
  interestRateBp: interestRateBp,
  interestMethod: method,
  termCount: termCount,
  frequency: frequency,
  intervalDays: intervalDays,
  startOn: startOn,
  firstDueOn: firstDueOn,
  paymentAccountId: paymentAccountId,
  recordDisbursement: recordDisbursement,
  disbursementAccountAmountMinor: disbursementAmount,
  alreadyPaidCount: alreadyPaidCount,
);

Map<String, String> _v(LoanDraft d) => LoanValidator.validate(d, accounts: _accounts);

void main() {
  test('valid draft has no errors', () {
    expect(_v(_draft(paymentAccountId: 'dop')), isEmpty);
  });

  test('name', () {
    expect(_v(_draft(name: '  ')).keys, contains('name'));
    expect(_v(_draft(name: 'x' * 81)).keys, contains('name'));
  });

  test('currency', () {
    expect(_v(_draft(currencyCode: 'ZZZ')).keys, contains('currency'));
  });

  test('principal', () {
    expect(_v(_draft(principalMinor: 0)).keys, contains('principal'));
    expect(_v(_draft(principalMinor: 1000000000000001)).keys, contains('principal'));
  });

  test('rate', () {
    expect(_v(_draft(interestRateBp: -1)).keys, contains('rate'));
    expect(_v(_draft(interestRateBp: 100001)).keys, contains('rate'));
    expect(_v(_draft(interestRateBp: 100000)).keys, isNot(contains('rate')));
  });

  test('term', () {
    expect(_v(_draft(termCount: 0)).keys, contains('term'));
    expect(_v(_draft(termCount: 601)).keys, contains('term'));
    expect(_v(_draft(termCount: 600)).keys, isNot(contains('term')));
  });

  test('open-ended only without interest', () {
    expect(_v(_draft(termCount: null)).keys, contains('method'));
    expect(_v(_draft(termCount: null, method: InterestMethod.none, interestRateBp: 0)), isEmpty);
  });

  test('intervalDays', () {
    expect(_v(_draft(frequency: LoanFrequency.custom)).keys, contains('intervalDays'));
    expect(
      _v(_draft(frequency: LoanFrequency.custom, intervalDays: 0)).keys,
      contains('intervalDays'),
    );
    expect(
      _v(_draft(frequency: LoanFrequency.custom, intervalDays: 367)).keys,
      contains('intervalDays'),
    );
    expect(_v(_draft(frequency: LoanFrequency.custom, intervalDays: 45)), isEmpty);
    expect(_v(_draft(intervalDays: 7)).keys, contains('intervalDays'));
  });

  test('firstDueOn', () {
    expect(_v(_draft(firstDueOn: '2025-12-31')).keys, contains('firstDueOn'));
    expect(_v(_draft(firstDueOn: '2026-01-01')), isEmpty);
  });

  test('alreadyPaid', () {
    expect(_v(_draft(alreadyPaidCount: -1)).keys, contains('alreadyPaid'));
    expect(_v(_draft(alreadyPaidCount: 12)).keys, contains('alreadyPaid'));
    expect(_v(_draft(alreadyPaidCount: 11)), isEmpty);
  });

  test('alreadyPaid needs a term and no disbursement', () {
    expect(
      _v(
        _draft(alreadyPaidCount: 1, termCount: null, method: InterestMethod.none),
      ).keys,
      contains('alreadyPaid'),
    );
    expect(
      _v(_draft(alreadyPaidCount: 1, paymentAccountId: 'dop', recordDisbursement: true)).keys,
      contains('alreadyPaid'),
    );
    expect(_v(_draft(alreadyPaidCount: 1, paymentAccountId: 'dop')), isEmpty);
  });

  test('payment account', () {
    expect(_v(_draft(paymentAccountId: 'old')).keys, contains('paymentAccount'));
    expect(_v(_draft(paymentAccountId: 'nope')).keys, contains('paymentAccount'));
  });

  test('disbursement needs payment account', () {
    expect(_v(_draft(recordDisbursement: true)).keys, contains('paymentAccount'));
  });

  test('cross-currency disbursement needs account amount', () {
    final e = _v(_draft(paymentAccountId: 'usd', recordDisbursement: true));
    expect(e.keys, contains('disbursementAmount'));
    expect(
      _v(_draft(paymentAccountId: 'usd', recordDisbursement: true, disbursementAmount: 5000)),
      isEmpty,
    );
    expect(_v(_draft(paymentAccountId: 'dop', recordDisbursement: true)), isEmpty);
  });
}
