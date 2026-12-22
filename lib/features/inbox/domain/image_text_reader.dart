import 'dart:typed_data';

import '../../../core/result/result.dart';

/// Largest image the reader accepts (10 MB).
const int kMaxImageBytes = 10 * 1024 * 1024;

/// Reads the text in an image, on the device. The image and the text are never
/// stored. Failures are [ImageTextFailure].
abstract class ImageTextReader {
  bool get supported;

  Future<Result<String>> read(Uint8List bytes);

  /// Frees what the reader keeps between reads (for example a web worker).
  Future<void> release() async {}
}
