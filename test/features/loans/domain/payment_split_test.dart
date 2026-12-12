import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

LoanInstallment inst({
  int principal = 8000,
  int interest = 1500,
  int insurance = 500,
  int paid = 0,
}) => LoanInstallment(
  id: 'i1',
  loanId: 'l1',
  seq: 1,
  dueOn: '2026-01-01',
  principalMinor: principal,
  interestMinor: interest,
  insuranceMinor: insurance,
  paidMinor: paid,
  status: paid > 0 ? InstallmentStatus.partial : InstallmentStatus.due,
);

int sum(SplitParts p) => p.feeMinor + p.insuranceMinor + p.interestMinor + p.principalMinor;

void main() {
  group('propose', () {
    test('exact payment of a fresh installment', () {
      final r = PaymentSplit.propose(installment: inst(), amountMinor: 10000);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 8000,
      ));
      expect(r.excessMinor, 0);
    });

    test('partial covers insurance, then interest, then part of principal', () {
      final r = PaymentSplit.propose(installment: inst(), amountMinor: 3000);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 1000,
      ));
      expect(r.excessMinor, 0);
    });

    test('partial inside the insurance only', () {
      final r = PaymentSplit.propose(installment: inst(), amountMinor: 300);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 300, interestMinor: 0, principalMinor: 0));
    });

    test('partial inside the interest', () {
      final r = PaymentSplit.propose(installment: inst(), amountMinor: 1000);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 500, interestMinor: 500, principalMinor: 0));
    });

    test('overpay leaves excess', () {
      final r = PaymentSplit.propose(installment: inst(), amountMinor: 12500);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 8000,
      ));
      expect(r.excessMinor, 2500);
    });

    test('prior paid inside the insurance proposes the rest', () {
      final r = PaymentSplit.propose(installment: inst(paid: 200), amountMinor: 10000);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 300,
        interestMinor: 1500,
        principalMinor: 8000,
      ));
      expect(r.excessMinor, 200);
    });

    test('prior paid inside the interest proposes the rest', () {
      final r = PaymentSplit.propose(installment: inst(paid: 1000), amountMinor: 9000);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 0, interestMinor: 1000, principalMinor: 8000));
      expect(r.excessMinor, 0);
    });

    test('prior paid inside the principal proposes the rest', () {
      final r = PaymentSplit.propose(installment: inst(paid: 4000), amountMinor: 6000);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 6000));
      expect(r.excessMinor, 0);
    });

    test('prior paid with a smaller new amount', () {
      final r = PaymentSplit.propose(installment: inst(paid: 1000), amountMinor: 1200);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 0, interestMinor: 1000, principalMinor: 200));
    });

    test('non-positive amount throws', () {
      expect(() => PaymentSplit.propose(installment: inst(), amountMinor: 0), throwsArgumentError);
      expect(() => PaymentSplit.propose(installment: inst(), amountMinor: -5), throwsArgumentError);
    });
  });

  group('toAccountCurrency', () {
    test('USD to DOP with residue sums to the account amount', () {
      final r = PaymentSplit.toAccountCurrency(
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 1333, principalMinor: 8667),
        accountAmountMinor: 589999,
      );
      expect(sum(r), 589999);
      expect(r.feeMinor, 0);
      // 1333 * 589999 / 10000 = 78646.8667 -> 78647
      expect(r.interestMinor, 78647);
      expect(r.principalMinor, 589999 - 78647);
    });

    test('zero parts stay zero', () {
      final r = PaymentSplit.toAccountCurrency(
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 10000),
        accountAmountMinor: 589999,
      );
      expect(r, (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 589999));
    });

    test('principal zero puts residue on interest', () {
      final r = PaymentSplit.toAccountCurrency(
        parts: (feeMinor: 1, insuranceMinor: 0, interestMinor: 1, principalMinor: 0),
        accountAmountMinor: 3,
      );
      // fee_c = round(1.5) = 2 (half-even), interest takes A - fee_c = 1.
      expect(r.principalMinor, 0);
      expect(sum(r), 3);
      expect(r.interestMinor, 3 - r.feeMinor);
    });

    test('only fee: all goes to fee', () {
      final r = PaymentSplit.toAccountCurrency(
        parts: (feeMinor: 7, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
        accountAmountMinor: 100,
      );
      expect(r, (feeMinor: 100, insuranceMinor: 0, interestMinor: 0, principalMinor: 0));
    });

    test('A = 1 never yields negative parts', () {
      for (final parts in <SplitParts>[
        (feeMinor: 1, insuranceMinor: 0, interestMinor: 1, principalMinor: 1),
        (feeMinor: 1, insuranceMinor: 0, interestMinor: 1, principalMinor: 0),
        (feeMinor: 1, insuranceMinor: 0, interestMinor: 0, principalMinor: 1),
        (feeMinor: 0, insuranceMinor: 0, interestMinor: 1, principalMinor: 1),
        (feeMinor: 5, insuranceMinor: 0, interestMinor: 5, principalMinor: 1),
        (feeMinor: 3, insuranceMinor: 0, interestMinor: 3, principalMinor: 2),
      ]) {
        final r = PaymentSplit.toAccountCurrency(parts: parts, accountAmountMinor: 1);
        expect(r.feeMinor, greaterThanOrEqualTo(0));
        expect(r.interestMinor, greaterThanOrEqualTo(0));
        expect(r.principalMinor, greaterThanOrEqualTo(0));
        expect(sum(r), 1);
        if (parts.principalMinor == 0) expect(r.principalMinor, 0);
      }
    });

    test('invalid inputs throw', () {
      expect(
        () => PaymentSplit.toAccountCurrency(
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
          accountAmountMinor: 10,
        ),
        throwsArgumentError,
      );
      expect(
        () => PaymentSplit.toAccountCurrency(
          parts: (feeMinor: 1, insuranceMinor: 0, interestMinor: 1, principalMinor: 1),
          accountAmountMinor: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('remaining', () {
    test('fresh installment owes every part', () {
      expect(PaymentSplit.remaining(inst()), (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 8000,
      ));
    });

    test('paid amount is applied insurance, interest, principal', () {
      expect(PaymentSplit.remaining(inst(paid: 2500)), (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: 0,
        principalMinor: 7500,
      ));
      expect(PaymentSplit.remaining(inst(paid: 1000)), (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: 1000,
        principalMinor: 8000,
      ));
    });
  });

  group('overRemaining', () {
    test('lists each part above what is left of it', () {
      final i = inst(paid: 1000);
      expect(
        PaymentSplit.overRemaining(i, (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 1000,
          principalMinor: 8000,
        )),
        isEmpty,
      );
      expect(
        PaymentSplit.overRemaining(i, (
          feeMinor: 0,
          insuranceMinor: 1,
          interestMinor: 1001,
          principalMinor: 0,
        )),
        {'insurance', 'interest'},
      );
      expect(
        PaymentSplit.overRemaining(i, (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: 8001,
        )),
        {'principal'},
      );
    });
  });

  group('per-part paid (R25)', () {
    LoanPayment pay(
      String inst,
      LoanPaymentKind kind, {
      int i = 0,
      int p = 0,
      int f = 0,
      int s = 0,
    }) => LoanPayment(
      id: '$inst-$kind-$i-$p-$f-$s',
      loanId: 'l1',
      installmentId: inst,
      paidOn: '2026-01-01',
      kind: kind,
      interestMinor: i,
      principalMinor: p,
      feeMinor: f,
      insuranceMinor: s,
    );

    test('recorded sums only installment payments of that installment', () {
      final payments = [
        pay('i1', LoanPaymentKind.installment, p: 5000),
        pay('i1', LoanPaymentKind.installment, i: 300, s: 100, f: 700),
        pay('i2', LoanPaymentKind.installment, p: 999),
        pay('i1', LoanPaymentKind.extra, p: 777),
      ];
      expect(PaymentSplit.recorded('i1', payments), (
        feeMinor: 0,
        insuranceMinor: 100,
        interestMinor: 300,
        principalMinor: 5000,
      ));
    });

    test('recorded parts win over the waterfall of paidMinor', () {
      // Reviewer example: 5000 paid as principal only.
      final i = inst(paid: 5000);
      const rec = (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000);
      final paid = PaymentSplit.paid(i, recorded: rec);
      expect(paid, rec);
      expect(PaymentSplit.remaining(i, paid: paid), (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 3000,
      ));
      expect(
        PaymentSplit.overRemaining(i, (
          feeMinor: 0,
          insuranceMinor: 500,
          interestMinor: 1500,
          principalMinor: 3000,
        ), paid: paid),
        isEmpty,
      );
      expect(
        PaymentSplit.overRemaining(i, (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: 3001,
        ), paid: paid),
        {'principal'},
      );
      final r = PaymentSplit.propose(installment: i, amountMinor: 2500, paid: paid);
      expect(r.parts, (feeMinor: 0, insuranceMinor: 500, interestMinor: 1500, principalMinor: 500));
    });

    test('a row without payment rows (paid at creation) uses the waterfall', () {
      expect(PaymentSplit.paid(inst(paid: 10000)), (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 1500,
        principalMinor: 8000,
      ));
      expect(PaymentSplit.paid(inst(paid: 1000)), (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 500,
        principalMinor: 0,
      ));
    });

    test('paidMinor above the recorded parts goes insurance, interest, principal on the rest', () {
      const rec = (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000);
      expect(PaymentSplit.paid(inst(paid: 6000), recorded: rec), (
        feeMinor: 0,
        insuranceMinor: 500,
        interestMinor: 500,
        principalMinor: 5000,
      ));
    });
  });

  group('insurance and out-of-installment charges', () {
    LoanInstallment ins() => inst(principal: 10000, interest: 2000, insurance: 1500);

    test('propose waterfalls insurance, interest, principal and never assigns fee', () {
      final r = PaymentSplit.propose(installment: ins(), amountMinor: 9000);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 1500,
        interestMinor: 2000,
        principalMinor: 5500,
      ));
      expect(r.excessMinor, 0);
    });

    test('overpay leaves excess over the whole installment', () {
      final r = PaymentSplit.propose(installment: ins(), amountMinor: 20000);
      expect(r.parts, (
        feeMinor: 0,
        insuranceMinor: 1500,
        interestMinor: 2000,
        principalMinor: 10000,
      ));
      expect(r.excessMinor, 6500);
    });

    test('recorded ignores the payment fee', () {
      final payments = [
        const LoanPayment(
          id: 'p1',
          loanId: 'l1',
          installmentId: 'i1',
          paidOn: '2026-01-01',
          kind: LoanPaymentKind.installment,
          principalMinor: 100,
          feeMinor: 700,
        ),
      ];
      final rec = PaymentSplit.recorded('i1', payments);
      expect(rec.feeMinor, 0);
      expect(rec.principalMinor, 100);
    });

    test('a late fee never counts toward the installment paid parts', () {
      final i = ins();
      const rec = (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 100);
      expect(PaymentSplit.paid(i, recorded: rec).feeMinor, 0);
      expect(PaymentSplit.remaining(i, paid: rec).feeMinor, 0);
    });

    test('overRemaining ignores the fee part', () {
      expect(
        PaymentSplit.overRemaining(ins(), (
          feeMinor: 99999,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: 0,
        )),
        isEmpty,
      );
    });

    test('toAccountCurrency converts insurance and sums exactly', () {
      final r = PaymentSplit.toAccountCurrency(
        parts: (feeMinor: 0, insuranceMinor: 1500, interestMinor: 2000, principalMinor: 5500),
        accountAmountMinor: 589999,
      );
      expect(sum(r), 589999);
      expect(r.insuranceMinor, greaterThan(0));
      expect(r.feeMinor, 0);
    });

    test(
      'toAccountCurrency with zero principal puts residue on interest, insurance only on insurance',
      () {
        final a = PaymentSplit.toAccountCurrency(
          parts: (feeMinor: 0, insuranceMinor: 3, interestMinor: 4, principalMinor: 0),
          accountAmountMinor: 11,
        );
        expect(a.principalMinor, 0);
        expect(sum(a), 11);
        final b = PaymentSplit.toAccountCurrency(
          parts: (feeMinor: 0, insuranceMinor: 3, interestMinor: 0, principalMinor: 0),
          accountAmountMinor: 11,
        );
        expect(b, (feeMinor: 0, insuranceMinor: 11, interestMinor: 0, principalMinor: 0));
      },
    );
  });
}
