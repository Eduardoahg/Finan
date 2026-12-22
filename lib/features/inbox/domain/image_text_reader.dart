import 'dart:typed_data';

import '../../../core/result/result.dart';

/// Largest image the reader accepts (10 MB).
const int kMaxImageBytes = 10 * 1024 * 1024;

/// A line of text and where it is in the image, in pixels (y grows down).
class TextLine {
  const TextLine(
    this.text, {
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.slope = 0,
  });

  final String text;
  final int left;
  final int top;
  final int right;
  final int bottom;

  /// How many pixels the line goes down every 1000 to the right; 0 when the
  /// reader already straightened it.
  final int slope;
}

/// Reads the text in an image, on the device. The image and the text are never
/// stored. Failures are [ImageTextFailure].
abstract class ImageTextReader {
  bool get supported;

  Future<Result<String>> read(Uint8List bytes);

  /// The same text line by line with its position, for documents where the
  /// labels and the amounts are in different columns.
  Future<Result<List<TextLine>>> readLines(Uint8List bytes);

  /// Frees what the reader keeps between reads (for example a web worker).
  Future<void> release() async {}
}
