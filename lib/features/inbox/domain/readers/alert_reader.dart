import '../read_alert.dart';
import 'general_reader.dart';
import 'popular_reader.dart';

/// Reads one bank alert format. Returns null when the text is not that
/// format (or carries no usable amount).
abstract interface class AlertReader {
  ReadAlert? read(String text);
}

/// Entry point: tries the bank readers first, then the general one.
abstract final class AlertReaders {
  static const maxInputChars = 10000;

  /// Cuts [text] to [maxInputChars], turns NBSP into spaces and CR/CRLF
  /// into `\n`, and blanks every other control character except tabs.
  static String normalize(String text) {
    final cut = text.length > maxInputChars ? text.substring(0, maxInputChars) : text;
    return cut
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp('[\u00A0\u2007\u202F]'), ' ')
        .replaceAll(RegExp('[\u0000-\u0008\u000B-\u001F\u007F]'), ' ');
  }

  static ReadAlert? read(String text, {required String baseCurrency}) {
    final clean = normalize(text);
    final readers = <AlertReader>[const PopularReader(), GeneralReader(baseCurrency: baseCurrency)];
    for (final reader in readers) {
      final alert = reader.read(clean);
      if (alert != null) return alert;
    }
    return null;
  }
}
