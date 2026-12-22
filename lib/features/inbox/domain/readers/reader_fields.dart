import '../read_alert.dart';

/// Field finders shared by the alert readers.
abstract final class ReaderFields {
  static final _dmy = RegExp(r'\b(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})\b');
  static final _iso = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
  static final _last4 = [
    RegExp(r'terminad[ao]\s{0,3}en\s{0,3}(\d{4})\b', caseSensitive: false),
    RegExp(r'\*{2,8}\s?(\d{4})\b'),
    RegExp(r'\b[xX](\d{4})\b'),
  ];

  /// First real date of [text] as `YYYY-MM-DD` (`D/M/AAAA`, `D/M/AA` or
  /// ISO), or null.
  static String? dateOf(String text) {
    final iso = _iso.firstMatch(text);
    if (iso != null) {
      final d = _valid(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
      );
      if (d != null) return d;
    }
    final m = _dmy.firstMatch(text);
    if (m == null) return null;
    var year = int.parse(m.group(3)!);
    if (year < 100) year += 2000;
    return _valid(year, int.parse(m.group(2)!), int.parse(m.group(1)!));
  }

  static String? _valid(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 2000 || y > 2100) return null;
    final date = DateTime.utc(y, m, d);
    if (date.month != m || date.day != d) return null;
    return '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
  }

  static String? last4Of(String text) {
    for (final p in _last4) {
      final m = p.firstMatch(text);
      if (m != null) return m.group(1);
    }
    return null;
  }

  /// Kind by keywords in lower-cased [lower]; null when none is found.
  static AlertKind? kindOf(String lower) {
    if (lower.contains('declinad') ||
        lower.contains('rechazad') ||
        lower.contains('denegad') ||
        lower.contains('no aprobad') ||
        lower.contains('no fue aprobad')) {
      return AlertKind.declined;
    }
    if (lower.contains('retiro')) return AlertKind.withdrawal;
    if (lower.contains('depósito') ||
        lower.contains('deposito') ||
        lower.contains('crédito a su') ||
        lower.contains('credito a su') ||
        lower.contains('crédito por') ||
        lower.contains('credito por') ||
        lower.contains('nómina') ||
        lower.contains('nomina') ||
        lower.contains('has recibido') ||
        lower.contains('recibiste')) {
      return AlertKind.income;
    }
    if (lower.contains('consumo') ||
        lower.contains('compra') ||
        lower.contains('pago') ||
        lower.contains('cargo') ||
        lower.contains('débito') ||
        lower.contains('debito')) {
      return AlertKind.expense;
    }
    return null;
  }
}
