import '../domain/image_text_reader.dart';
import 'image_text_reader_channel.dart';
import 'unsupported_image_text_reader.dart';

/// Picks the reader for this platform (Android and Windows read through the
/// `finan/ocr` channel; anything else has no reader).
ImageTextReader createImageTextReader() {
  final channel = MethodChannelImageTextReader();
  return channel.supported ? channel : UnsupportedImageTextReader();
}
