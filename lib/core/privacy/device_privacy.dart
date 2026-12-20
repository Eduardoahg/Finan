import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../logging/app_logger.dart';
import '../supabase/secure_session_storage.dart';

part 'device_privacy.g.dart';

enum PrivacyFlag {
  hideAmounts('finan.privacy.hide_amounts'),
  blockScreenshots('finan.privacy.block_screenshots');

  const PrivacyFlag(this.key);

  final String key;
}

/// Privacy choices of this device, for any account. No method throws.
class DevicePrivacyStore {
  const DevicePrivacyStore(this._store);

  final KeyValueStore _store;

  /// The choices that are on.
  Future<Set<PrivacyFlag>> read() async {
    final on = <PrivacyFlag>{};
    for (final flag in PrivacyFlag.values) {
      try {
        if (await _store.read(flag.key) != null) on.add(flag);
      } on Object {
        AppLogger.warning('privacy setting unreadable');
      }
    }
    return on;
  }

  Future<void> write(PrivacyFlag flag, {required bool on}) async {
    try {
      await (on ? _store.write(flag.key, '1') : _store.delete(flag.key));
    } on Object {
      AppLogger.warning('privacy setting not saved');
    }
  }
}

/// Screenshots and screen recording, which only Android 13+ lets choose.
class ScreenshotGuard {
  const ScreenshotGuard();

  static const MethodChannel _channel = MethodChannel('finan/privacy');

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> supported() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('canBlockScreenshots') ?? false;
    } on Object {
      return false;
    }
  }

  /// Whether it was applied.
  Future<bool> setBlocked({required bool blocked}) async {
    if (!_android) return false;
    try {
      await _channel.invokeMethod<void>('setBlockScreenshots', blocked);
      return true;
    } on Object {
      AppLogger.warning('screenshot setting not applied');
      return false;
    }
  }
}

/// Choices found when the app started. Overridden in `bootstrap`.
@Riverpod(keepAlive: true)
Set<PrivacyFlag> initialPrivacy(Ref ref) => const {};

@Riverpod(keepAlive: true)
DevicePrivacyStore devicePrivacyStore(Ref ref) => DevicePrivacyStore(FlutterSecureKeyValueStore());

@Riverpod(keepAlive: true)
Future<bool> canBlockScreenshots(Ref ref) => const ScreenshotGuard().supported();

@Riverpod(keepAlive: true)
class BlockScreenshots extends _$BlockScreenshots {
  @override
  bool build() => ref.watch(initialPrivacyProvider).contains(PrivacyFlag.blockScreenshots);

  /// Whether it was applied.
  Future<bool> set({required bool on}) async {
    if (!await const ScreenshotGuard().setBlocked(blocked: on)) return false;
    state = on;
    await ref.read(devicePrivacyStoreProvider).write(PrivacyFlag.blockScreenshots, on: on);
    return true;
  }
}
