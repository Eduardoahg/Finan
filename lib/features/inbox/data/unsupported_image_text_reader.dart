import 'dart:typed_data';

import '../../../core/result/result.dart';
import '../domain/image_text_reader.dart';

/// Used where no image reader exists.
final class UnsupportedImageTextReader extends ImageTextReader {
  @override
  bool get supported => false;

  @override
  Future<Result<String>> read(Uint8List bytes) async =>
      const Err(ImageTextFailure(ImageTextError.unreadable));

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) async =>
      const Err(ImageTextFailure(ImageTextError.unreadable));
}
