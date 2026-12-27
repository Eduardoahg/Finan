import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result/result.dart';
import '../../core/supabase/secure_session_storage.dart';
import '../settings/providers.dart';
import 'data/appearance_store.dart';
import 'domain/appearance.dart';

part 'providers.g.dart';

/// Look found on this device when the app started. Overridden in
/// `bootstrap`, so the first frame already has it.
@Riverpod(keepAlive: true)
Appearance initialAppearance(Ref ref) => Appearance.original;

@Riverpod(keepAlive: true)
AppearanceStore appearanceStore(Ref ref) => AppearanceStore(FlutterSecureKeyValueStore());

/// Look saved in the account; null while it has none or is still loading.
@Riverpod(keepAlive: true)
Appearance? savedAppearance(Ref ref) => ref.watch(appSettingsProvider).value?.appearance;

/// Look on screen: the one in the settings of the account, which syncs. While
/// the account has none, the one this device had stays, and it is not saved
/// to the account until the user changes something.
@Riverpod(keepAlive: true)
class AppearanceSettings extends _$AppearanceSettings {
  Future<void> _saving = Future.value();
  Future<void> _copying = Future.value();
  int _pending = 0;

  @override
  Appearance build() {
    ref.listen(savedAppearanceProvider, (_, look) {
      // Our own quick changes are still being saved: what arrives is older.
      if (look == null || look == state || _pending > 0) return;
      state = look;
      _copy(look);
    });
    return ref.read(savedAppearanceProvider) ?? ref.watch(initialAppearanceProvider);
  }

  Future<Result<void>> setAccent(String token) => _set(state.copyWith(accent: token));

  Future<Result<void>> toggle(HomeSection section) => _set(state.toggled(section));

  Future<Result<void>> move(HomeSection section, {required bool up}) =>
      _set(state.moved(section, up: up));

  Future<Result<void>> reset() => _set(Appearance.original);

  /// Shows [look] at once and saves it. If it cannot be saved, the saved one
  /// comes back.
  Future<Result<void>> _set(Appearance look) async {
    if (look == state) return const Ok(null);
    final before = state;
    state = look;
    _pending++;
    // One at a time: quick taps must not leave an older look saved.
    final write = _saving.then((_) => ref.read(settingsRepositoryProvider).setAppearance(look));
    _saving = write;
    final result = await write;
    _pending--;
    if (result is Err && _pending == 0) {
      state = ref.read(savedAppearanceProvider) ?? before;
    } else if (result is Ok) {
      _copy(look);
    }
    return result;
  }

  /// One at a time as well, so the last look is the one that stays.
  void _copy(Appearance look) {
    final store = ref.read(appearanceStoreProvider);
    _copying = _copying.then((_) => store.write(look));
  }
}
