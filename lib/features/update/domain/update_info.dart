import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

import 'release_version.dart';

part 'update_info.freezed.dart';

/// Platforms with an installer. The names are keys of the manifest.
enum UpdateTarget {
  android('apk'),
  windows('exe');

  const UpdateTarget(this.extension);

  final String extension;
}

/// Installer of one platform, named and measured by the manifest.
@freezed
abstract class UpdateFile with _$UpdateFile {
  const factory UpdateFile({
    required String name,
    required int size,

    /// SHA-256 of the file, in lowercase hexadecimal.
    required String sha256,
  }) = _UpdateFile;
}

/// A published version. [file] is null on Web, where updating is reloading.
@freezed
abstract class UpdateInfo with _$UpdateInfo {
  const factory UpdateInfo({
    required ReleaseVersion version,
    required String notes,
    UpdateFile? file,
  }) = _UpdateInfo;

  static const int maxNotesLength = 4000;
  static const int maxFileBytes = 500 * 1000 * 1000;

  static final RegExp _fileName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$');

  static final RegExp _sha256 = RegExp(r'^[0-9a-f]{64}$');

  /// Reads `finan-update.json` for [target]. It comes from the network and is
  /// not trusted: null if anything is off, or if [target] has no file in it.
  static UpdateInfo? tryParse(String text, UpdateTarget target) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json case {
      'format': 'finan-update',
      'version': final String versionText,
      'notes': final String notes,
      'files': final Map<String, Object?> files,
    }) {
      final version = ReleaseVersion.tryParse(versionText);
      if (version == null) return null;
      if (files[target.name]
          case {'name': final String name, 'size': final int size, 'sha256': final String sha256}
          when _fileName.hasMatch(name) &&
              name.endsWith('.${target.extension}') &&
              size > 0 &&
              size <= maxFileBytes &&
              _sha256.hasMatch(sha256)) {
        return UpdateInfo(
          version: version,
          notes: notes.length > maxNotesLength ? notes.substring(0, maxNotesLength) : notes,
          file: UpdateFile(name: name, size: size, sha256: sha256),
        );
      }
    }
    return null;
  }
}
