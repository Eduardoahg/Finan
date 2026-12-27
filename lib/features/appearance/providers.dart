import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/supabase/secure_session_storage.dart';
import 'data/appearance_store.dart';
import 'domain/appearance.dart';

part 'providers.g.dart';

/// Look found when the app started. Overridden in `bootstrap`, so the first
/// frame already has it.
@Riverpod(keepAlive: true)
Appearance initialAppearance(Ref ref) => Appearance.original;

@Riverpod(keepAlive: true)
AppearanceStore appearanceStore(Ref ref) => AppearanceStore(FlutterSecureKeyValueStore());

@Riverpod(keepAlive: true)
class AppearanceSettings extends _$AppearanceSettings {
  Future<void> _saving = Future.value();

  @override
  Appearance build() => ref.watch(initialAppearanceProvider);

  void setAccent(String token) => _set(state.copyWith(accent: token));

  void toggle(HomeSection section) => _set(state.toggled(section));

  void move(HomeSection section, {required bool up}) => _set(state.moved(section, up: up));

  void reset() => _set(Appearance.original);

  void _set(Appearance look) {
    if (look == state) return;
    state = look;
    // One at a time: quick taps must not leave an older look saved.
    final store = ref.read(appearanceStoreProvider);
    _saving = _saving.then((_) => store.write(look));
    unawaited(_saving);
  }
}
