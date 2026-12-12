import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/money/rounding.dart';
import '../../recurring/domain/scheduled_movement.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'loan.dart';
import 'payment_split.dart';

/// Turns open loan installments into [ScheduledMovement]s.
abstract final class InstallmentMovements {
  /// A loan takes part when it is active and has a payment account. Its open
  /// installments are the input, so interest-only loans (no term) count too.
  static bool qualifies(Loan loan) =>
      loan.status == LoanStatus.active && loan.paymentAccountId != null;

  /// Remaining amount of an open installment (0 when not open).
  static int remainingMinor(LoanInstallment i) {
    if (i.status != InstallmentStatus.due && i.status != InstallmentStatus.partial) return 0;
    final left = i.totalMinor - i.paidMinor;
    return left > 0 ? left : 0;
  }

  /// Rates `'FROM>TO'` between the given currencies, crossed through
  /// [baseCurrency] from the latest rates into it. A pair with no known
  /// rate, or a crossed rate outside `(0, 1000000 × kFxOne]`, is null.
  /// Half-even, BigInt.
  static Map<String, int?> pairRates({
    required Iterable<(String, String)> pairs,
    required Map<String, int> latestRatesToBase,
    required String baseCurrency,
  }) {
    int? toBase(String code) => code == baseCurrency ? kFxOne : latestRatesToBase[code];
    final out = <String, int?>{};
    for (final (from, to) in pairs) {
      if (from == to) continue;
      final f = toBase(from);
      final t = toBase(to);
      if (f == null || t == null || f <= 0 || t <= 0) {
        out['$from>$to'] = null;
        continue;
      }
      final rate = divRoundHalfEven(BigInt.from(f) * BigInt.from(kFxOne), BigInt.from(t));
      // Same bounds as a typed rate; keeps toInt() exact on Web.
      out['$from>$to'] = rate <= BigInt.zero || rate > BigInt.from(_maxRateE8)
          ? null
          : rate.toInt();
    }
    return out;
  }

  static const _maxRateE8 = 1000000 * kFxOne;

  /// Movements of the open installments in [open].
  ///
  /// Only `due` / `partial` installments of qualifying loans count, for the
  /// REMAINING amount, split fee -> interest -> principal. Overdue ones are
  /// dated [today].
  ///
  /// Payable: payment account -total, loan account +principal (a transfer
  /// with `toAmountMinor`), interest + fee as an expense with the category
  /// `interestCategoryIds[payable]` and insurance as its own expense with
  /// [insuranceCategoryId]; principal is never an expense. Receivable mirrors
  /// it with an income and `interestCategoryIds[receivable]` (insurance folds
  /// into that income: it has no income category of its own).
  ///
  /// [rateE8ByPair] holds `'LOAN>ACCOUNT'` rates; when the currencies differ
  /// and the rate is missing the installment goes to `withoutRate`.
  /// [accountCurrency] maps account id -> currency code. [recordedParts]
  /// (installment id -> Σ parts of its payments) gives what each part of a
  /// partial row already received (R25), so the split matches what the
  /// next payment will book.
  static ({List<ScheduledMovement> movements, List<LoanInstallment> withoutRate}) forLoans({
    required List<(Loan, LoanInstallment)> open,
    required String today,
    required Map<String, int?> rateE8ByPair,
    required Map<String, String> accountCurrency,
    required Map<LoanDirection, String?> interestCategoryIds,
    String? insuranceCategoryId,
    Map<String, SplitParts> recordedParts = const {},
  }) {
    final movements = <ScheduledMovement>[];
    final withoutRate = <LoanInstallment>[];
    for (final (loan, inst) in open) {
      if (!qualifies(loan)) continue;
      final remaining = remainingMinor(inst);
      if (remaining <= 0) continue;
      final payId = loan.paymentAccountId!;
      final payCurrency = accountCurrency[payId];
      if (payCurrency == null) continue;

      final loanParts = PaymentSplit.propose(
        installment: inst,
        amountMinor: remaining,
        paid: PaymentSplit.paid(inst, recorded: recordedParts[inst.id]),
      ).parts;
      var acctParts = loanParts;
      if (payCurrency != loan.currencyCode) {
        final rate = rateE8ByPair['${loan.currencyCode}>$payCurrency'];
        final from = Currency.tryParse(loan.currencyCode);
        final to = Currency.tryParse(payCurrency);
        if (rate == null || rate <= 0 || from == null || to == null) {
          withoutRate.add(inst);
          continue;
        }
        final converted = FxConverter.convert(
          amountMinor: remaining,
          from: from,
          to: to,
          rateE8: rate,
        );
        if (converted <= 0) continue;
        acctParts = PaymentSplit.toAccountCurrency(parts: loanParts, accountAmountMinor: converted);
      }

      final date = inst.dueOn.compareTo(today) < 0 ? today : inst.dueOn;
      final payable = loan.direction == LoanDirection.payable;
      final insuranceAcct = payable ? acctParts.insuranceMinor : 0;
      final extraAcct =
          acctParts.interestMinor + acctParts.feeMinor + (payable ? 0 : acctParts.insuranceMinor);
      if (loanParts.principalMinor > 0 || acctParts.principalMinor > 0) {
        movements.add(
          payable
              ? ScheduledMovement(
                  date: date,
                  kind: TransactionKind.transfer,
                  accountId: payId,
                  amountMinor: acctParts.principalMinor,
                  currencyCode: payCurrency,
                  toAccountId: loan.accountId,
                  toAmountMinor: loanParts.principalMinor,
                  label: loan.name,
                  loanId: loan.id,
                  countsAsOutflow: true,
                )
              : ScheduledMovement(
                  date: date,
                  kind: TransactionKind.transfer,
                  accountId: loan.accountId,
                  amountMinor: loanParts.principalMinor,
                  currencyCode: loan.currencyCode,
                  toAccountId: payId,
                  toAmountMinor: acctParts.principalMinor,
                  label: loan.name,
                  loanId: loan.id,
                ),
        );
      }
      if (extraAcct > 0) {
        movements.add(
          ScheduledMovement(
            date: date,
            kind: payable ? TransactionKind.expense : TransactionKind.income,
            accountId: payId,
            amountMinor: extraAcct,
            currencyCode: payCurrency,
            categoryId: interestCategoryIds[loan.direction],
            label: loan.name,
            loanId: loan.id,
          ),
        );
      }
      if (insuranceAcct > 0) {
        movements.add(
          ScheduledMovement(
            date: date,
            kind: TransactionKind.expense,
            accountId: payId,
            amountMinor: insuranceAcct,
            currencyCode: payCurrency,
            categoryId: insuranceCategoryId,
            label: loan.name,
            loanId: loan.id,
          ),
        );
      }
    }
    return (movements: movements, withoutRate: withoutRate);
  }
}
