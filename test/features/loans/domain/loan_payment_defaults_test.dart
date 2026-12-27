import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_payment_defaults.dart';
import 'package:flutter_test/flutter_test.dart';

LoanPayment _p(String on, LoanPaymentKind kind) =>
    LoanPayment(id: '$on-${kind.name}', loanId: 'l1', paidOn: on, kind: kind);

LoanInstallment _i(int seq, InstallmentStatus status) => LoanInstallment(
  id: 'i$seq',
  loanId: 'l1',
  seq: seq,
  dueOn: '2027-0$seq-01',
  principalMinor: 100,
  interestMinor: 0,
  status: status,
);

void main() {
  group('paidOn', () {
    test('today when there is no later payment', () {
      expect(LoanPaymentDefaults.paidOn('2026-12-10', const []), '2026-12-10');
      expect(
        LoanPaymentDefaults.paidOn('2026-12-10', [_p('2026-12-01', LoanPaymentKind.installment)]),
        '2026-12-10',
      );
    });

    test('the latest payment date when it is after today (disbursement ignored)', () {
      expect(
        LoanPaymentDefaults.paidOn('2026-12-10', [
          _p('2026-12-15', LoanPaymentKind.extra),
          _p('2026-12-12', LoanPaymentKind.installment),
          _p('2026-12-30', LoanPaymentKind.disbursement),
        ]),
        '2026-12-15',
      );
    });
  });

  group('blocksPayoff', () {
    final rows = [
      _i(1, InstallmentStatus.due),
      _i(2, InstallmentStatus.due),
      _i(3, InstallmentStatus.due),
    ];
    bool blocks(int minor, String on, {String? paying, List<LoanInstallment>? of}) =>
        LoanPaymentDefaults.blocksPayoff(
          of ?? rows,
          principalMinor: minor,
          remainingMinor: 300,
          paidOn: on,
          payingId: paying,
        );

    test('only when the payment clears the capital with a row already due', () {
      expect(blocks(299, '2027-02-15'), isFalse);
      expect(blocks(300, '2027-02-15'), isTrue);
      expect(blocks(301, '2027-02-15'), isTrue);
      expect(blocks(300, '2026-12-31'), isFalse);
      // The due day counts as due, as in the repository.
      expect(blocks(300, '2027-01-01'), isTrue);
    });

    test('the installment paid in the same step and the settled ones do not count', () {
      expect(blocks(300, '2027-01-15', paying: 'i1'), isFalse);
      expect(blocks(300, '2027-02-15', paying: 'i1'), isTrue);
      expect(
        blocks(
          300,
          '2027-02-15',
          of: [
            _i(1, InstallmentStatus.paid),
            _i(2, InstallmentStatus.skipped),
            _i(3, InstallmentStatus.due),
          ],
        ),
        isFalse,
      );
    });

    test('nothing owed never blocks', () {
      expect(
        LoanPaymentDefaults.blocksPayoff(
          rows,
          principalMinor: 0,
          remainingMinor: 0,
          paidOn: '2027-02-15',
        ),
        isFalse,
      );
    });
  });

  test('canUndo ignores the disbursement', () {
    expect(LoanPaymentDefaults.canUndo([_p('2026-12-01', LoanPaymentKind.disbursement)]), isFalse);
    expect(LoanPaymentDefaults.canUndo([_p('2026-12-01', LoanPaymentKind.writeOff)]), isTrue);
  });

  test('the closing cost is not a payment to undo nor a default date', () {
    final cost = _p('2027-03-01', LoanPaymentKind.closingCost);
    final paid = _p('2027-01-01', LoanPaymentKind.installment);
    expect(LoanPaymentDefaults.canUndo([cost]), isFalse);
    expect(LoanPaymentDefaults.undoTarget([paid, cost]), paid);
    expect(LoanPaymentDefaults.paidOn('2026-12-01', [cost]), '2026-12-01');
  });

  test('undoTarget is the last revertible payment in recording order (R32)', () {
    final later = _p('2027-02-01', LoanPaymentKind.installment);
    final backDated = _p('2027-01-01', LoanPaymentKind.extra);
    final disbursement = _p('2026-12-01', LoanPaymentKind.disbursement);
    expect(LoanPaymentDefaults.undoTarget([later, backDated, disbursement]), backDated);
    expect(LoanPaymentDefaults.undoTarget([disbursement]), isNull);
  });

  test('oldestOpen picks the lowest due or partial seq', () {
    final rows = [
      _i(3, InstallmentStatus.due),
      _i(1, InstallmentStatus.paid),
      _i(2, InstallmentStatus.partial),
    ];
    expect(LoanPaymentDefaults.oldestOpen(rows)?.seq, 2);
    expect(LoanPaymentDefaults.oldestOpen([_i(1, InstallmentStatus.paid)]), isNull);
  });

  test('splitAccountAmount scales half-even and keeps the exact sum', () {
    // 1000 * 300 / 400 = 750.
    expect(
      LoanPaymentDefaults.splitAccountAmount(
        accountAmountMinor: 1000,
        installmentMinor: 300,
        totalMinor: 400,
      ),
      (installmentMinor: 750, extraMinor: 250),
    );
    // 5 * 1 / 2 = 2.5 -> 2 (half-even).
    expect(
      LoanPaymentDefaults.splitAccountAmount(
        accountAmountMinor: 5,
        installmentMinor: 1,
        totalMinor: 2,
      ),
      (installmentMinor: 2, extraMinor: 3),
    );
  });
}
