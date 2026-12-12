import 'package:finan_app/features/loans/domain/installment_movements.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/recurring/domain/scheduled_movement.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

Loan _loan({
  String id = 'l1',
  LoanDirection direction = LoanDirection.payable,
  String currency = 'DOP',
  String? paymentAccountId = 'pay',
  int? termCount = 12,
  LoanStatus status = LoanStatus.active,
}) => Loan(
  id: id,
  name: 'Banco',
  direction: direction,
  accountId: 'loanacc',
  paymentAccountId: paymentAccountId,
  principalMinor: 100000,
  currencyCode: currency,
  interestRateBp: 1200,
  interestMethod: InterestMethod.french,
  startOn: '2027-01-01',
  termCount: termCount,
  frequency: LoanFrequency.monthly,
  status: status,
  remainingPrincipalMinor: 100000,
);

LoanInstallment _inst({
  String dueOn = '2027-01-10',
  int principal = 8000,
  int interest = 1500,
  int insurance = 500,
  int paid = 0,
  InstallmentStatus status = InstallmentStatus.due,
}) => LoanInstallment(
  id: 'i1',
  loanId: 'l1',
  seq: 1,
  dueOn: dueOn,
  principalMinor: principal,
  interestMinor: interest,
  insuranceMinor: insurance,
  paidMinor: paid,
  status: status,
);

({List<ScheduledMovement> movements, List<LoanInstallment> withoutRate}) _run(
  List<(Loan, LoanInstallment)> open, {
  Map<String, int?> rates = const {},
  Map<String, String> accounts = const {'pay': 'DOP', 'loanacc': 'DOP'},
}) => InstallmentMovements.forLoans(
  open: open,
  today: '2027-01-01',
  rateE8ByPair: rates,
  accountCurrency: accounts,
  interestCategoryIds: const {
    LoanDirection.payable: 'cat-exp',
    LoanDirection.receivable: 'cat-inc',
  },
);

void main() {
  test('payable DOP installment: transfer of principal + expense of interest and insurance', () {
    final r = InstallmentMovements.forLoans(
      open: [(_loan(), _inst())],
      today: '2027-01-01',
      rateE8ByPair: const {},
      accountCurrency: const {'pay': 'DOP', 'loanacc': 'DOP'},
      interestCategoryIds: const {LoanDirection.payable: 'cat-exp'},
    );
    expect(r.withoutRate, isEmpty);
    expect(r.movements, hasLength(2));
    final t = r.movements[0];
    expect(t.date, '2027-01-10');
    expect(t.kind, TransactionKind.transfer);
    expect(t.accountId, 'pay');
    expect(t.amountMinor, 8000);
    expect(t.toAccountId, 'loanacc');
    expect(t.toAmountMinor, 8000);
    expect(t.countsAsOutflow, isTrue);
    expect(t.loanId, 'l1');
    final e = r.movements[1];
    expect(e.kind, TransactionKind.expense);
    expect(e.accountId, 'pay');
    expect(e.amountMinor, 2000);
    expect(e.categoryId, 'cat-exp');
  });

  test('receivable mirrors: loan account out, payment in, income of interest', () {
    final r = InstallmentMovements.forLoans(
      open: [(_loan(direction: LoanDirection.receivable), _inst())],
      today: '2027-01-01',
      rateE8ByPair: const {},
      accountCurrency: const {'pay': 'DOP', 'loanacc': 'DOP'},
      interestCategoryIds: const {LoanDirection.receivable: 'cat-inc'},
    );
    final t = r.movements[0];
    expect(t.kind, TransactionKind.transfer);
    expect(t.accountId, 'loanacc');
    expect(t.toAccountId, 'pay');
    expect(t.amountMinor, 8000);
    expect(t.toAmountMinor, 8000);
    expect(t.countsAsOutflow, isFalse);
    final i = r.movements[1];
    expect(i.kind, TransactionKind.income);
    expect(i.accountId, 'pay');
    expect(i.amountMinor, 2000);
    expect(i.categoryId, 'cat-inc');
  });

  test('overdue installment is dated today', () {
    final r = _run([(_loan(), _inst(dueOn: '2026-12-01'))]);
    expect(r.movements.map((m) => m.date).toSet(), {'2027-01-01'});
  });

  test(
    'partial installment moves only the remaining part, insurance then interest then principal',
    () {
      final r = _run([(_loan(), _inst(paid: 3000, status: InstallmentStatus.partial))]);
      // insurance 500 + interest 1500 = 2000 paid first, then 1000 of principal: 7000 left.
      expect(r.movements, hasLength(1));
      expect(r.movements[0].kind, TransactionKind.transfer);
      expect(r.movements[0].amountMinor, 7000);
    },
  );

  test('paid and skipped installments are ignored', () {
    final r = _run([
      (_loan(), _inst(status: InstallmentStatus.paid, paid: 10000)),
      (_loan(), _inst(status: InstallmentStatus.skipped)),
    ]);
    expect(r.movements, isEmpty);
    expect(r.withoutRate, isEmpty);
  });

  test('loan without payment account, without term, or not active is ignored', () {
    final r = _run([
      (_loan(paymentAccountId: null), _inst()),
      (_loan(termCount: null), _inst()),
      (_loan(status: LoanStatus.paid), _inst()),
    ]);
    expect(r.movements, isEmpty);
    expect(r.withoutRate, isEmpty);
  });

  test('USD loan with DOP account converts with the latest pair rate; sums are exact', () {
    // 1 USD = 58.75 DOP
    final r = _run(
      [(_loan(currency: 'USD'), _inst())],
      rates: const {'USD>DOP': 5875000000},
      accounts: const {'pay': 'DOP', 'loanacc': 'USD'},
    );
    // 100.00 USD * 58.75 = 5875.00 DOP = 587500 minor.
    final transfer = r.movements.firstWhere((m) => m.kind == TransactionKind.transfer);
    final expense = r.movements.firstWhere((m) => m.kind == TransactionKind.expense);
    expect(transfer.currencyCode, 'DOP');
    expect(transfer.toAmountMinor, 8000); // loan currency
    expect(transfer.amountMinor + expense.amountMinor, 587500);
    expect(expense.amountMinor, 117500); // 20.00 USD of interest+fee
  });

  test('missing pair rate sends the installment to withoutRate with no movements', () {
    final r = _run(
      [(_loan(currency: 'USD'), _inst())],
      accounts: const {'pay': 'DOP', 'loanacc': 'USD'},
    );
    expect(r.movements, isEmpty);
    expect(r.withoutRate.map((i) => i.id), ['i1']);
  });

  test('pairRates crosses through the base currency', () {
    final rates = InstallmentMovements.pairRates(
      pairs: const [('USD', 'DOP'), ('EUR', 'USD'), ('DOP', 'USD'), ('GBP', 'DOP')],
      latestRatesToBase: const {'USD': 5875000000, 'EUR': 6462500000},
      baseCurrency: 'DOP',
    );
    expect(rates['USD>DOP'], 5875000000);
    expect(rates['EUR>USD'], 110000000); // 64.625 / 58.75 = 1.10
    expect(rates['DOP>USD'], 1702128); // 1/58.75 = 0.01702128
    expect(rates['GBP>DOP'], isNull);
  });

  test('pairRates treats an out-of-range crossed rate as no rate', () {
    // 1 DOP per 1e-8 XYZ crossed into XYZ would be 1e16 (> 2^53 on Web).
    final rates = InstallmentMovements.pairRates(
      pairs: const [('USD', 'XYZ'), ('XYZ', 'USD')],
      latestRatesToBase: const {'USD': 5875000000, 'XYZ': 1},
      baseCurrency: 'DOP',
    );
    expect(rates.containsKey('USD>XYZ'), isTrue);
    expect(rates['USD>XYZ'], isNull);
    expect(rates['XYZ>USD'], isNull); // rounds to 0
  });

  test('a partial row uses its recorded parts, not the waterfall (R25)', () {
    // 5000 paid as principal only: still owes insurance 500, interest 1500,
    // principal 3000 — what the next payment will book.
    final r = InstallmentMovements.forLoans(
      open: [(_loan(), _inst(paid: 5000, status: InstallmentStatus.partial))],
      today: '2027-01-01',
      rateE8ByPair: const {},
      accountCurrency: const {'pay': 'DOP', 'loanacc': 'DOP'},
      interestCategoryIds: const {LoanDirection.payable: 'cat-exp'},
      recordedParts: const {
        'i1': (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000),
      },
    );
    final t = r.movements.singleWhere((m) => m.kind == TransactionKind.transfer);
    expect(t.amountMinor, 3000);
    final e = r.movements.singleWhere((m) => m.kind == TransactionKind.expense);
    expect(e.amountMinor, 2000);
  });
}
