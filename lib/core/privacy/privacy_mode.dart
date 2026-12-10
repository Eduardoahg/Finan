import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'privacy_mode.g.dart';

/// When true, every amount rendered through `AmountText` is masked.
/// In-memory for now; persisted with the security settings in Phase 4.
@Riverpod(keepAlive: true)
class PrivacyMode extends _$PrivacyMode {
  @override
  bool build() => false;

  void toggle() => state = !state;
}
