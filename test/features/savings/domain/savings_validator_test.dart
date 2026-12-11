import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/domain/savings_validator.dart';
import 'package:flutter_test/flutter_test.dart';

SavingsProfileDraft _draft({
  SavingsKind kind = SavingsKind.demand,
  Compounding compounding = Compounding.monthly,
  int withholdingBp = 1000,
  int dayCount = 360,
  String? startOn,
  String? lockedUntil,
  int? termMonths,
  CertificatePayout? payout,
  String? payoutAccountId,
  int? earlyPenaltyBp,
  int initialRateBp = 650,
  String initialRateFrom = '2026-01-01',
}) => SavingsProfileDraft(
  accountId: 'a1',
  institution: SavingsInstitution.bank,
  kind: kind,
  compounding: compounding,
  withholdingBp: withholdingBp,
  dayCount: dayCount,
  startOn: startOn ?? (kind == SavingsKind.certificate ? '2026-01-01' : null),
  lockedUntil: lockedUntil,
  termMonths: termMonths,
  payout: payout,
  payoutAccountId: payoutAccountId,
  earlyPenaltyBp: earlyPenaltyBp,
  initialRateBp: initialRateBp,
  initialRateFrom: initialRateFrom,
);

Map<String, String> _v(
  SavingsProfileDraft d, {
  AccountType type = AccountType.savings,
}) => SavingsValidator.validate(
  d,
  accountType: type,
  accountOpeningDate: '2026-01-01',
);

void main() {
  group('SavingsValidator', () {
    test('valid draft has no errors', () {
      expect(_v(_draft()), isEmpty);
    });

    test('non-savings account', () {
      expect(_v(_draft(), type: AccountType.checking).keys, ['account']);
    });

    test('day count is 360 or 365', () {
      expect(_v(_draft(dayCount: 365)), isEmpty);
      expect(_v(_draft(dayCount: 360)), isEmpty);
      expect(_v(_draft(dayCount: 364)).keys, ['dayCount']);
      expect(_v(_draft(dayCount: 0)).keys, ['dayCount']);
    });

    test('certificate start date must be a real date', () {
      SavingsProfileDraft cert(String? startOn) => SavingsProfileDraft(
        accountId: 'a1',
        institution: SavingsInstitution.bank,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        termMonths: 12,
        payout: CertificatePayout.reinvest,
        startOn: startOn,
        initialRateBp: 650,
        initialRateFrom: '2026-01-01',
      );
      expect(_v(cert(null)).keys, ['startOn']);
      expect(_v(cert('2026-02-30')).keys, ['startOn']);
      expect(_v(cert('26-01-01')).keys, ['startOn']);
      expect(_v(cert('2026-01-31')), isEmpty);
    });

    test('rate range', () {
      expect(_v(_draft(initialRateBp: -1)).keys, ['rate']);
      expect(_v(_draft(initialRateBp: 100001)).keys, ['rate']);
      expect(_v(_draft(initialRateBp: 0)), isEmpty);
      expect(_v(_draft(initialRateBp: 100000)), isEmpty);
    });

    test('withholding range', () {
      expect(_v(_draft(withholdingBp: -1)).keys, ['withholding']);
      expect(_v(_draft(withholdingBp: 10001)).keys, ['withholding']);
      expect(_v(_draft(withholdingBp: 0)), isEmpty);
    });

    test('christmas needs simple interest', () {
      expect(
        _v(_draft(kind: SavingsKind.christmas)).keys,
        ['compounding'],
      );
      expect(
        _v(_draft(kind: SavingsKind.christmas, compounding: Compounding.none)),
        isEmpty,
      );
    });

    test('atMaturity only for certificates', () {
      expect(
        _v(_draft(compounding: Compounding.atMaturity)).keys,
        ['compounding'],
      );
    });

    test('certificate term', () {
      SavingsProfileDraft cert(int? term) => _draft(
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        termMonths: term,
        payout: CertificatePayout.reinvest,
      );
      expect(_v(cert(null)).keys, ['term']);
      expect(_v(cert(0)).keys, ['term']);
      expect(_v(cert(601)).keys, ['term']);
      expect(_v(cert(12)), isEmpty);
      expect(_v(cert(600)), isEmpty);
    });

    test('certificate payout account', () {
      SavingsProfileDraft cert(String? payoutAccount) => _draft(
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        termMonths: 12,
        payout: CertificatePayout.account,
        payoutAccountId: payoutAccount,
      );
      expect(_v(cert(null)).keys, ['payoutAccount']);
      expect(_v(cert('a1')).keys, ['payoutAccount']);
      expect(_v(cert('a2')), isEmpty);
    });

    test('early penalty range', () {
      SavingsProfileDraft cert(int p) => _draft(
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        termMonths: 12,
        payout: CertificatePayout.reinvest,
        earlyPenaltyBp: p,
      );
      expect(_v(cert(-1)).keys, ['penalty']);
      expect(_v(cert(10001)).keys, ['penalty']);
      expect(_v(cert(5000)), isEmpty);
    });

    test('programmed lockedUntil must be after opening', () {
      SavingsProfileDraft prog(String d) =>
          _draft(kind: SavingsKind.programmed, lockedUntil: d);
      expect(_v(prog('2026-01-01')).keys, ['lockedUntil']);
      expect(_v(prog('2025-12-31')).keys, ['lockedUntil']);
      expect(_v(prog('2026-01-02')), isEmpty);
    });

    test('initialRateFrom malformed', () {
      expect(_v(_draft(initialRateFrom: '2026-1-1')).keys, ['rateFrom']);
      expect(_v(_draft(initialRateFrom: '2026-02-30')).keys, ['rateFrom']);
      expect(_v(_draft(initialRateFrom: '')).keys, ['rateFrom']);
    });
  });

  group('RateParser', () {
    test('parses to basis points', () {
      expect(RateParser.parse('6,50'), 650);
      expect(RateParser.parse('6.5'), 650);
      expect(RateParser.parse('6'), 600);
      expect(RateParser.parse('0'), 0);
      expect(RateParser.parse('0,25'), 25);
      expect(RateParser.parse('1000'), 100000);
    });

    test('rejects invalid', () {
      expect(RateParser.parse('6,505'), isNull);
      expect(RateParser.parse('-1'), isNull);
      expect(RateParser.parse('1000,01'), isNull);
      expect(RateParser.parse(''), isNull);
      expect(RateParser.parse('abc'), isNull);
      expect(RateParser.parse('6,'), isNull);
    });
  });

  group('SavingsDefaults', () {
    test('by kind', () {
      for (final i in SavingsInstitution.values) {
        expect(
          SavingsDefaults.forInstitution(i, SavingsKind.demand),
          (compounding: Compounding.monthly, withholdingBp: 1000),
        );
        expect(
          SavingsDefaults.forInstitution(i, SavingsKind.christmas).compounding,
          Compounding.none,
        );
        expect(
          SavingsDefaults.forInstitution(i, SavingsKind.certificate)
              .compounding,
          Compounding.atMaturity,
        );
      }
    });
  });
}
