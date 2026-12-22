import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/receipt_camera.dart';

/// [ReceiptCamera] over the `finan/camera` channel (Android only; anywhere
/// else it is not supported).
final class MethodChannelReceiptCamera implements ReceiptCamera {
  MethodChannelReceiptCamera({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('finan/camera');

  final MethodChannel _channel;

  @override
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<Result<Uint8List?>> takePhoto() async {
    const failed = Err<Uint8List?>(ImageTextFailure(ImageTextError.unreadable));
    if (!supported) return failed;
    try {
      return Ok(await _channel.invokeMethod<Uint8List>('takePhoto'));
    } on Object catch (e) {
      AppLogger.warning('camera channel call failed (${e.runtimeType})');
      return failed;
    }
  }
}
