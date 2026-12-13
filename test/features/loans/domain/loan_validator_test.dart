import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/loans/domain/loan_validator.dart';
import 'package:finan_app/features/transactions/domain/transaction_validator.dart';
import 'package:flutter_test/flutter_test.dart';

const _accounts = <String, AccountFacts>{
  'dop': (currencyCode: 'DOP', isArchived: false),
  'usd': (currencyCode: 'USD', isArchived: false),
  'old': (currencyCode: 'DOP', isArchived: true),
  'card': (currencyCode: 'DOP', isArchived: false),
};

const _cards = {'card'};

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
  LoanDirection direction = LoanDirection.payable,
  int closingCostMinor = 0,
  LateFeeKind lateFeeKind = LateFeeKind.none,
  int lateFeeBp = 0,
  int lateFeeMinor = 0,
  int lateGraceDays = 0,
  int prepayPenaltyBp = 0,
  int? prepayPenaltyMonths,
  String? collateralNote,
  List<LoanInsuranceDraft> insurances = const [],
  List<LoanGuaranteeDraft> guarantees = const [],
}) => LoanDraft(
  name: name,
  direction: direction,
  closingCostMinor: closingCostMinor,
  lateFeeKind: lateFeeKind,
  lateFeeBp: lateFeeBp,
  lateFeeMinor: lateFeeMinor,
  lateGraceDays: lateGraceDays,
  prepayPenaltyBp: prepayPenaltyBp,
  prepayPenaltyMonths: prepayPenaltyMonths,
  collateralNote: collateralNote,
  insurances: insurances,
  guarantees: guarantees,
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
    expect(_v(_draft(interestRateBp: 1000001)).keys, contains('rate'));
    expect(_v(_draft(interestRateBp: 1000000)).keys, isNot(contains('rate')));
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
      _v(_draft(alreadyPaidCount: 1, termCount: null, method: InterestMethod.none)).keys,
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

  group('RD terms', () {
    const ins = LoanInsuranceDraft(
      kind: InsuranceKind.life,
      amountMinor: 500,
      effectiveOn: '2026-01-01',
    );
    const guar = LoanGuaranteeDraft(accountId: 'dop', amountMinor: 1000);

    test('interestOnly: no term, rate > 0', () {
      expect(
        _v(_draft(method: InterestMethod.interestOnly, termCount: null, interestRateBp: 2400)),
        isEmpty,
      );
      expect(
        _v(_draft(method: InterestMethod.interestOnly, termCount: 12, interestRateBp: 2400)).keys,
        contains('term'),
      );
      expect(
        _v(_draft(method: InterestMethod.interestOnly, termCount: null, interestRateBp: 0)).keys,
        contains('rate'),
      );
    });

    test('rate above max', () {
      expect(_v(_draft(interestRateBp: 1000001)).keys, contains('rate'));
    });

    test('late fee', () {
      expect(_v(_draft(lateFeeKind: LateFeeKind.percent, lateFeeBp: 0)).keys, contains('lateFee'));
      expect(
        _v(_draft(lateFeeKind: LateFeeKind.percent, lateFeeBp: 500)).keys,
        isNot(contains('lateFee')),
      );
      expect(_v(_draft(lateFeeKind: LateFeeKind.fixed, lateFeeMinor: 0)).keys, contains('lateFee'));
    });

    test('late grace', () {
      expect(_v(_draft(lateGraceDays: 61)).keys, contains('lateGrace'));
      expect(_v(_draft(lateGraceDays: 60)).keys, isNot(contains('lateGrace')));
    });

    test('prepay penalty', () {
      expect(_v(_draft(prepayPenaltyMonths: 0)).keys, contains('prepayMonths'));
      expect(_v(_draft(prepayPenaltyMonths: 601)).keys, contains('prepayMonths'));
      expect(_v(_draft(prepayPenaltyBp: 10001)).keys, contains('prepayPenalty'));
      expect(_v(_draft(prepayPenaltyBp: 200, prepayPenaltyMonths: 24)), isEmpty);
    });

    test('collateral note length', () {
      expect(_v(_draft(collateralNote: 'x' * 201)).keys, contains('collateralNote'));
      expect(_v(_draft(collateralNote: 'x' * 200)).keys, isNot(contains('collateralNote')));
    });

    test('insurances', () {
      expect(_v(_draft(insurances: const [ins])), isEmpty);
      expect(
        _v(
          _draft(
            insurances: const [
              LoanInsuranceDraft(
                kind: InsuranceKind.life,
                amountMinor: 0,
                effectiveOn: '2026-01-01',
              ),
            ],
          ),
        ).keys,
        contains('insurances'),
      );
      expect(
        _v(_draft(direction: LoanDirection.receivable, insurances: const [ins])).keys,
        contains('insurances'),
      );
    });

    test('insurance label length', () {
      LoanInsuranceDraft withLabel(int n) => LoanInsuranceDraft(
        kind: InsuranceKind.life,
        label: 'x' * n,
        amountMinor: 500,
        effectiveOn: '2026-01-01',
      );
      expect(_v(_draft(insurances: [withLabel(60)])), isEmpty);
      expect(_v(_draft(insurances: [withLabel(61)])).keys, contains('insurances'));
    });

    test('guarantees', () {
      expect(_v(_draft(guarantees: const [guar])), isEmpty);
      expect(
        _v(_draft(direction: LoanDirection.receivable, guarantees: const [guar])).keys,
        contains('guarantees'),
      );
      expect(
        _v(_draft(guarantees: const [LoanGuaranteeDraft(accountId: 'dop', amountMinor: 0)])).keys,
        contains('guarantees'),
      );
    });

    test('closing cost', () {
      expect(
        _v(_draft(closingCostMinor: 100000, paymentAccountId: 'dop')).keys,
        contains('closingCost'),
      );
      expect(
        _v(
          _draft(
            direction: LoanDirection.receivable,
            closingCostMinor: 100,
            paymentAccountId: 'dop',
          ),
        ).keys,
        contains('closingCost'),
      );
      expect(_v(_draft(closingCostMinor: 100)).keys, contains('closingCost'));
      expect(_v(_draft(closingCostMinor: 100, paymentAccountId: 'dop')), isEmpty);
    });
  });

  group('card plans', () {
    LoanDraft purchase() =>
        _draft(
          paymentAccountId: 'card',
          interestRateBp: 0,
          method: InterestMethod.none,
          termCount: 6,
        ).copyWith(
          cardAccountId: 'card',
          cardPlanKind: CardPlanKind.installmentPurchase,
          purchaseCategoryId: 'cat',
        );
    LoanDraft extra() => purchase().copyWith(
      cardPlanKind: CardPlanKind.extraFinancing,
      purchaseCategoryId: null,
      disbursementAccountId: 'dop',
      recordDisbursement: true,
    );
    Map<String, String> vc(LoanDraft d) =>
        LoanValidator.validate(d, accounts: _accounts, creditCardIds: _cards);

    test('valid plans have no errors', () {
      expect(vc(purchase()), isEmpty);
      expect(vc(extra()), isEmpty);
      expect(
        vc(purchase().copyWith(interestMethod: InterestMethod.french, interestRateBp: 1800)),
        isEmpty,
      );
    });

    test('card plan rejects late fee, insurance and receivable', () {
      expect(
        vc(purchase().copyWith(lateFeeKind: LateFeeKind.fixed, lateFeeMinor: 100)).keys,
        contains('lateFee'),
      );
      expect(
        vc(
          purchase().copyWith(
            insurances: const [
              LoanInsuranceDraft(
                kind: InsuranceKind.life,
                amountMinor: 100,
                effectiveOn: '2026-01-01',
              ),
            ],
          ),
        ).keys,
        contains('insurances'),
      );
      expect(
        vc(purchase().copyWith(direction: LoanDirection.receivable)).keys,
        contains('direction'),
      );
      expect(vc(purchase().copyWith(prepayPenaltyBp: 100)).keys, contains('prepayPenalty'));
      expect(vc(purchase().copyWith(lateGraceDays: 3)).keys, contains('lateFee'));
      expect(
        vc(purchase().copyWith(collateralKind: CollateralKind.vehicle)).keys,
        contains('collateral'),
      );
      expect(
        vc(
          purchase().copyWith(
            guarantees: const [LoanGuaranteeDraft(accountId: 'dop', amountMinor: 100)],
          ),
        ).keys,
        contains('guarantees'),
      );
    });

    test('method, rate and term', () {
      expect(vc(purchase().copyWith(interestRateBp: 100)).keys, contains('method'));
      expect(
        vc(purchase().copyWith(interestMethod: InterestMethod.french, interestRateBp: 0)).keys,
        contains('method'),
      );
      expect(
        vc(purchase().copyWith(interestMethod: InterestMethod.flat, interestRateBp: 100)).keys,
        contains('method'),
      );
      expect(vc(purchase().copyWith(termCount: null)).keys, contains('term'));
    });

    test('card and payment account', () {
      expect(
        vc(purchase().copyWith(cardAccountId: 'dop', paymentAccountId: 'dop')).keys,
        contains('card'),
      );
      expect(vc(purchase().copyWith(cardAccountId: null)).keys, contains('card'));
      expect(vc(purchase().copyWith(paymentAccountId: 'dop')).keys, contains('paymentAccount'));
      expect(vc(purchase().copyWith(currencyCode: 'USD')).keys, contains('currency'));
      expect(
        vc(_draft(paymentAccountId: 'card').copyWith(cardAccountId: 'card')).keys,
        contains('card'),
      );
    });

    test('extra financing needs a destination other than the card', () {
      expect(
        vc(extra().copyWith(disbursementAccountId: null)).keys,
        contains('disbursementAccount'),
      );
      expect(
        vc(extra().copyWith(disbursementAccountId: 'card')).keys,
        contains('disbursementAccount'),
      );
      expect(vc(extra().copyWith(purchaseCategoryId: 'cat')).keys, contains('purchaseCategory'));
    });

    test('extra financing already received: no destination, may have paid installments', () {
      final received = extra().copyWith(recordDisbursement: false, disbursementAccountId: null);
      expect(vc(received), isEmpty);
      expect(vc(received.copyWith(alreadyPaidCount: 3)), isEmpty);
      expect(vc(extra().copyWith(alreadyPaidCount: 3)).keys, contains('alreadyPaid'));
      expect(
        vc(received.copyWith(disbursementAccountId: 'card')).keys,
        contains('disbursementAccount'),
      );
    });

    test('an archived card blocks new plans but not editing existing ones', () {
      final archived = <String, AccountFacts>{
        ..._accounts,
        'card': (currencyCode: 'DOP', isArchived: true),
      };
      Map<String, String> va(LoanDraft d) =>
          LoanValidator.validate(d, accounts: archived, creditCardIds: _cards);
      expect(va(purchase()).keys, contains('card'));
      expect(va(purchase().copyWith(id: 'plan')), isEmpty);
      expect(va(extra().copyWith(id: 'plan')), isEmpty);
    });

    test('installment purchase needs a category and no disbursement', () {
      expect(vc(purchase().copyWith(purchaseCategoryId: null)).keys, contains('purchaseCategory'));
      expect(
        vc(purchase().copyWith(disbursementAccountId: 'dop')).keys,
        contains('disbursementAccount'),
      );
      expect(
        vc(purchase().copyWith(recordDisbursement: true)).keys,
        contains('disbursementAccount'),
      );
    });
  });

  test('disbursement account of a normal loan', () {
    expect(
      _v(
        _draft(
          paymentAccountId: 'dop',
          recordDisbursement: true,
        ).copyWith(disbursementAccountId: 'usd'),
      ).keys,
      contains('disbursementAmount'),
    );
    expect(_v(_draft(recordDisbursement: true).copyWith(disbursementAccountId: 'dop')), isEmpty);
    expect(
      _v(_draft().copyWith(disbursementAccountId: 'old')).keys,
      contains('disbursementAccount'),
    );
    expect(
      _v(_draft().copyWith(disbursementAccountId: 'nope')).keys,
      contains('disbursementAccount'),
    );
    expect(_v(_draft().copyWith(purchaseCategoryId: 'cat')).keys, contains('purchaseCategory'));
  });
}
