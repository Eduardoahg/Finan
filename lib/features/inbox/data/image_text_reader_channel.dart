import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/image_text_reader.dart';

/// [ImageTextReader] over the `finan/ocr` method channel (Android and
/// Windows, both read on the device).
///
/// Native contract: `readImage` takes the image bytes and returns the text,
/// or fails with a `PlatformException` coded `tooLarge`, `unreadable`,
/// `noText` or `noOcrLanguage`. Neither the image nor the text is logged.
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
  Future<Result<String>> read(Uint8List bytes) async {
    if (!supported || bytes.isEmpty) return const Err(ImageTextFailure(ImageTextError.unreadable));
    if (bytes.length > kMaxImageBytes) return const Err(ImageTextFailure(ImageTextError.tooLarge));
    try {
      final text = await _channel.invokeMethod<String>('readImage', bytes);
      if (text == null) return const Err(ImageTextFailure(ImageTextError.unreadable));
      if (text.trim().isEmpty) return const Err(ImageTextFailure(ImageTextError.noText));
      return Ok(text);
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
