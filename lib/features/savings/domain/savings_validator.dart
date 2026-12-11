import '../../accounts/domain/account.dart';
import 'savings_profile.dart';

abstract final class SavingsValidator {
  static const int maxRateBp = 100000;
  static const int maxBp = 10000;
  static const int maxTermMonths = 600;

  static final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static Map<String, String> validate(
    SavingsProfileDraft d, {
    required AccountType accountType,
    required String accountOpeningDate,
  }) {
    final errors = <String, String>{};

    if (accountType != AccountType.savings) {
      errors['account'] = 'El rendimiento solo aplica a cuentas de ahorro';
    }

    if (d.initialRateBp < 0 || d.initialRateBp > maxRateBp) {
      errors['rate'] = 'La tasa debe estar entre 0 y 1000 %';
    }
    if (!isDate(d.initialRateFrom)) {
      errors['rateFrom'] = 'Fecha de vigencia no válida';
    }

    if (d.dayCount != 360 && d.dayCount != 365) {
      errors['dayCount'] = 'La base de días debe ser 360 o 365';
    }

    if (d.withholdingBp < 0 || d.withholdingBp > maxBp) {
      errors['withholding'] = 'La retención debe estar entre 0 y 100 %';
    }

    final isCertificate = d.kind == SavingsKind.certificate;
    if (d.kind == SavingsKind.christmas && d.compounding != Compounding.none) {
      errors['compounding'] = 'El ahorro navideño es de interés simple';
    } else if (d.compounding == Compounding.atMaturity && !isCertificate) {
      errors['compounding'] = 'Al vencimiento solo aplica a certificados';
    }

    if (isCertificate) {
      final startOn = d.startOn;
      if (startOn == null || !isDate(startOn)) {
        errors['startOn'] = 'Fecha de inicio no válida';
      }
      final term = d.termMonths;
      if (term == null || term < 1 || term > maxTermMonths) {
        errors['term'] = 'El plazo debe estar entre 1 y $maxTermMonths meses';
      }
      final penalty = d.earlyPenaltyBp;
      if (penalty != null && (penalty < 0 || penalty > maxBp)) {
        errors['penalty'] = 'La penalidad debe estar entre 0 y 100 %';
      }
      if (d.payout == CertificatePayout.account) {
        final payoutAccount = d.payoutAccountId;
        if (payoutAccount == null || payoutAccount == d.accountId) {
          errors['payoutAccount'] = 'Elige otra cuenta para el pago del interés';
        }
      }
    }

    if (d.kind == SavingsKind.programmed) {
      final locked = d.lockedUntil;
      if (locked != null &&
          (!isDate(locked) || locked.compareTo(accountOpeningDate) <= 0)) {
        errors['lockedUntil'] =
            'La fecha de bloqueo debe ser posterior a la apertura';
      }
    }
    return errors;
  }

  /// Strict `YYYY-MM-DD` that is a real calendar date.
  static bool isDate(String s) {
    if (!_dateRe.hasMatch(s)) return false;
    final y = int.parse(s.substring(0, 4));
    final m = int.parse(s.substring(5, 7));
    final day = int.parse(s.substring(8, 10));
    final dt = DateTime.utc(y, m, day);
    return dt.year == y && dt.month == m && dt.day == day;
  }
}

/// Parses user text such as "6,50", "6.5" or "6" into basis points,
/// without going through `double`.
abstract final class RateParser {
  static const int maxBp = 100000;
  static final RegExp _re = RegExp(r'^(\d{1,4})(?:[.,](\d{1,2}))?$');

  static int? parse(String text) {
    final m = _re.firstMatch(text.trim());
    if (m == null) return null;
    final whole = int.parse(m.group(1)!);
    final frac = (m.group(2) ?? '').padRight(2, '0');
    final bp = whole * 100 + int.parse(frac.isEmpty ? '0' : frac);
    return bp > maxBp ? null : bp;
  }
}
