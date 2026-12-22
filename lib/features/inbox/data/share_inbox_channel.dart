import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/readers/alert_reader.dart';
import '../domain/share_inbox.dart';

/// [ShareInbox] over the `finan/share` method channel (Android only).
///
/// Native contract: `takePending` returns `null`, `{type: 'text', text}` or
/// `{type: 'image'}` once and forgets it; `readSharedImage` returns the text
/// or fails with a `PlatformException` coded `tooLarge`, `unreadable` or
/// `noText`; native calls `onShared` (no arguments) when something is shared
/// while the app runs. Nothing shared is ever logged.
class MethodChannelShareInbox implements ShareInbox {
  MethodChannelShareInbox({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('finan/share') {
    _controller = StreamController<void>.broadcast(
      onListen: () => _channel.setMethodCallHandler(_onCall),
      onCancel: () => _channel.setMethodCallHandler(null),
    );
  }

  final MethodChannel _channel;
  late final StreamController<void> _controller;

  @override
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method == 'onShared') _controller.add(null);
    return null;
  }

  @override
  Stream<void> get onShared => supported ? _controller.stream : const Stream.empty();

  @override
  Future<SharedPayload?> takePending() async {
    if (!supported) return null;
    try {
      final raw = await _channel.invokeMethod<Object?>('takePending');
      if (raw is! Map) return null;
      switch (raw['type']) {
        case 'text':
          final text = raw['text'];
          if (text is! String || text.trim().isEmpty) return null;
          final cut = text.length > AlertReaders.maxInputChars
              ? text.substring(0, AlertReaders.maxInputChars)
              : text;
          return SharedText(cut);
        case 'image':
          return const SharedImage();
        default:
          return null;
      }
    } on Object catch (e) {
      AppLogger.warning('share channel call failed (takePending, ${e.runtimeType})');
      return null;
    }
  }

  @override
  Future<void> clear() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('clear');
    } on MissingPluginException {
      // Native side without `clear` yet: nothing to forget.
    } on Object catch (e) {
      AppLogger.warning('share channel call failed (clear, ${e.runtimeType})');
    }
  }

  @override
  Future<Result<String>> readSharedImage() async {
    if (!supported) return const Err(ImageTextFailure(ImageTextError.unreadable));
    try {
      final text = await _channel.invokeMethod<String>('readSharedImage');
      if (text == null) return const Err(ImageTextFailure(ImageTextError.unreadable));
      return Ok(text);
    } on PlatformException catch (e) {
      return Err(
        ImageTextFailure(switch (e.code) {
          'tooLarge' => ImageTextError.tooLarge,
          'noText' => ImageTextError.noText,
          _ => ImageTextError.unreadable,
        }),
      );
    } on Object catch (e) {
      AppLogger.warning('share channel call failed (readSharedImage, ${e.runtimeType})');
      return const Err(ImageTextFailure(ImageTextError.unreadable));
    }
  }
}
