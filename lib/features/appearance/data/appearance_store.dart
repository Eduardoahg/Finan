import 'dart:convert';

import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';
import '../domain/appearance.dart';

/// Look of the app on this device, for any account. No method throws.
class AppearanceStore {
  const AppearanceStore(this._store);

  static const key = 'finan.appearance';

  final KeyValueStore _store;

  /// The saved look; the original one if there is none or it is damaged.
  Future<Appearance> read() async {
    try {
      final raw = await _store.read(key);
      return raw == null ? Appearance.original : _decode(jsonDecode(raw));
    } on Object {
      AppLogger.warning('appearance unreadable');
      return Appearance.original;
    }
  }

  Future<void> write(Appearance look) async {
    try {
      await (look == Appearance.original
          ? _store.delete(key)
          : _store.write(
              key,
              jsonEncode({
                'accent': look.accent,
                'sections': [for (final s in look.sections) s.name],
                'hidden': [for (final s in look.hidden) s.name],
              }),
            ));
    } on Object {
      AppLogger.warning('appearance not saved');
    }
  }

  static Appearance _decode(Object? json) {
    if (json is! Map<String, Object?>) return Appearance.original;
    final accent = json['accent'];
    return Appearance(
      accent: accent is String ? accent : Appearance.original.accent,
      sections: Appearance.complete(_sections(json['sections'])),
      hidden: _sections(json['hidden']).toSet(),
    );
  }

  static List<HomeSection> _sections(Object? names) {
    final byName = HomeSection.values.asNameMap();
    return [
      if (names is List)
        for (final name in names) ?byName[name],
    ];
  }
}
