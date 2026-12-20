import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'device_privacy.dart';

part 'privacy_mode.g.dart';

/// When true, every amount rendered through `AmountText` is masked.
/// Remembered on this device.
@Riverpod(keepAlive: true)
class PrivacyMode extends _$PrivacyMode {
  @override
  bool build() => ref.watch(initialPrivacyProvider).contains(PrivacyFlag.hideAmounts);

  void toggle() {
    state = !state;
    unawaited(ref.read(devicePrivacyStoreProvider).write(PrivacyFlag.hideAmounts, on: state));
  }
}
