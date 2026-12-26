import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/image_text_reader.dart';

/// The lines of a native `readLines` answer. Throws on a missing key or a wrong
/// type, so call it where that ends as [ImageTextError.unreadable].
List<TextLine> textLinesOf(List<Map<Object?, Object?>> found) => [
  for (final line in found)
    TextLine(
      line['text']! as String,
      left: line['left']! as int,
      top: line['top']! as int,
      right: line['right']! as int,
      bottom: line['bottom']! as int,
      slope: line['slope']! as int,
    ),
];

/// [ImageTextReader] over the `finan/ocr` method channel (Android and
/// Windows, both read on the device).
///
/// Native contract: `readImage` takes the image bytes and returns the text,
/// or fails with a `PlatformException` coded `tooLarge`, `unreadable`,
/// `noText` or `noOcrLanguage`. `readLines` takes the same and returns a list
/// of maps (`text`, `left`, `top`, `right`, `bottom`, `slope`). Neither the image nor the text is logged.
final class MethodChannelImageTextReader extends ImageTextReader {
  MethodChannelImageTextReader({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('finan/ocr');

  final MethodChannel _channel;

  @override
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows);

  @override
  Future<Result<String>> read(Uint8List bytes) => _call(bytes, () async {
    final text = await _channel.invokeMethod<String>('readImage', bytes);
    if (text == null) return const Err(ImageTextFailure(ImageTextError.unreadable));
    if (text.trim().isEmpty) return const Err(ImageTextFailure(ImageTextError.noText));
    return Ok(text);
  });

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) => _call(bytes, () async {
    final found = await _channel.invokeListMethod<Map<Object?, Object?>>('readLines', bytes);
    if (found == null) return const Err(ImageTextFailure(ImageTextError.unreadable));
    final lines = textLinesOf(found);
    if (lines.every((l) => l.text.trim().isEmpty)) {
      return const Err(ImageTextFailure(ImageTextError.noText));
    }
    return Ok(lines);
  });

  /// Checks [bytes], runs [call] and maps what the native side throws.
  Future<Result<T>> _call<T>(Uint8List bytes, Future<Result<T>> Function() call) async {
    if (!supported || bytes.isEmpty) return const Err(ImageTextFailure(ImageTextError.unreadable));
    if (bytes.length > kMaxImageBytes) return const Err(ImageTextFailure(ImageTextError.tooLarge));
    try {
      return await call();
    } on PlatformException catch (e) {
      return Err(
        ImageTextFailure(switch (e.code) {
          'tooLarge' => ImageTextError.tooLarge,
          'noText' => ImageTextError.noText,
          'noOcrLanguage' => ImageTextError.noOcrLanguage,
          _ => ImageTextError.unreadable,
        }),
      );
    } on MissingPluginException {
      // Native side not there yet (Windows before its reader lands).
      return const Err(ImageTextFailure(ImageTextError.unreadable));
    } on Object catch (e) {
      AppLogger.warning('ocr channel call failed (${e.runtimeType})');
      return const Err(ImageTextFailure(ImageTextError.unreadable));
    }
  }
}
