import 'dart:convert';

/// The bytes that the signature of `finan-update.json` covers: everything the
/// app uses from it. Null if [manifest] does not have the expected shape.
///
/// `tool/make_update_manifest.dart` signs these same bytes, so a change here
/// makes installed versions refuse every new update.
List<int>? updateSignedBytes(Object? manifest) {
  if (manifest case {
    'format': 'finan-update',
    'version': final String version,
    'notes': final String notes,
    'files': final Map<String, Object?> files,
  }) {
    final entries = <Object>[];
    for (final platform in files.keys.toList()..sort()) {
      if (files[platform] case {
        'name': final String name,
        'size': final int size,
        'sha256': final String sha256,
      }) {
        entries.add([platform, name, size, sha256]);
      } else {
        return null;
      }
    }
    return utf8.encode(jsonEncode(['finan-update-1', version, notes, entries]));
  }
  return null;
}
