/// Filters for untrusted notification text. Mirrored 1:1 by the Kotlin
/// listener; both share `notification_filter_cases.json`.
///
/// Word split is `[^a-z0-9]+` (not `\b`) on lowercased, accent-stripped text;
/// `\d` is ASCII-only. Mask separators are `[ \-./]`, so dates like
/// 17/12/2026 are masked too (accepted). Callers should pass [prepare]d text to
/// [looksLikeVerificationCode] and [hasMoneyHint].
abstract final class NotificationTextFilter {
  static const maxChars = 2000;

  static const _otpWords = {
    'codigo',
    'clave',
    'otp',
    'token',
    'contrasena',
    'pin',
    'verificacion',
    'code',
    'passcode',
    'password',
  };

  static const _moneyWords = {
    'rd',
    'dop',
    'usd',
    'peso',
    'pesos',
    'dolar',
    'dolares',
    'monto',
    'consumo',
    'compra',
    'debito',
    'credito',
    'transferencia',
    'deposito',
    'retiro',
  };

  static const _accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n'};

  static final _nonWord = RegExp('[^a-z0-9]+');
  // Digit run of 8+ digits with single space/hyphen/dot/slash separators.
  static final _longNumber = RegExp(r'\d(?:[ \-./]?\d){7,}');

  /// Lowercase and strip accents with a fixed table.
  static String _normalize(String text) {
    final lower = text.toLowerCase();
    final out = StringBuffer();
    for (final rune in lower.runes) {
      // Drop combining marks U+0300–U+036F (decomposed accents).
      if (rune >= 0x300 && rune <= 0x36f) continue;
      final ch = String.fromCharCode(rune);
      out.write(_accents[ch] ?? ch);
    }
    return out.toString();
  }

  static Set<String> _words(String text) =>
      _normalize(text).split(_nonWord).where((w) => w.isNotEmpty).toSet();

  /// True when the text contains an OTP/credential word (whole word).
  static bool looksLikeVerificationCode(String text) => _words(text).any(_otpWords.contains);

  /// Replaces every 8+ digit run by `••••` + its last 4 digits.
  static String maskLongNumbers(String text) => text.replaceAllMapped(_longNumber, (m) {
    final digits = m[0]!.replaceAll(RegExp(r'\D'), '');
    return '••••${digits.substring(digits.length - 4)}';
  });

  /// Cut to [maxChars], then mask.
  static String prepare(String text) =>
      maskLongNumbers(text.length > maxChars ? text.substring(0, maxChars) : text);

  /// True when the text has `$` or a money word (whole word).
  static bool hasMoneyHint(String text) =>
      text.contains(r'$') || _words(text).any(_moneyWords.contains);
}
