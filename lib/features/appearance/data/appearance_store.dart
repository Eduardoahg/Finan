import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';
import '../domain/appearance.dart';

/// Copy of the last look shown on this device, so the first frame (and the
/// welcome page) already has it. The settings of the account are the source
/// of truth. No method throws.
class AppearanceStore {
  const AppearanceStore(this._store);

  static const key = 'finan.appearance';

  final KeyValueStore _store;

  /// The original look if there is no copy or it is damaged.
  Future<Appearance> read() async {
    try {
      return Appearance.tryDecode(await _store.read(key)) ?? Appearance.original;
    } on Object {
      AppLogger.warning('appearance unreadable');
      return Appearance.original;
    }
  }

  Future<void> write(Appearance look) async {
    try {
      await _store.write(key, look.encode());
    } on Object {
      AppLogger.warning('appearance not saved');
    }
  }
}
