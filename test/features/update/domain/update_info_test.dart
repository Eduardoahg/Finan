import 'dart:convert';

import 'package:finan_app/features/update/domain/release_version.dart';
import 'package:finan_app/features/update/domain/update_info.dart';
import 'package:flutter_test/flutter_test.dart';

ReleaseVersion v(String text) => ReleaseVersion.tryParse(text)!;

Map<String, Object?> manifest() => {
  'format': 'finan-update',
  'version': '0.0.6',
  'notes': '- Algo nuevo',
  'files': {
    'android': {'name': 'finan-0.0.6.apk', 'size': 10, 'sha256': 'a' * 64},
    'windows': {'name': 'finan-0.0.6-setup.exe', 'size': 20, 'sha256': 'b' * 64},
  },
};

void main() {
  test('versions compare by number, not by text', () {
    expect(v('0.0.10') > v('0.0.9'), isTrue);
    expect(v('0.1.0') > v('0.0.99'), isTrue);
    expect(v('1.0.0') > v('1.0.0'), isFalse);
    expect(v('1.2.3').toString(), '1.2.3');
    for (final bad in ['', '1.0', '1.0.0-beta', 'v1.0.0', '1.0.0/..', ' 1.0.0', '-1.0.0']) {
      expect(ReleaseVersion.tryParse(bad), isNull, reason: bad);
    }
  });

  test('reads the file of each platform', () {
    final text = jsonEncode(manifest());
    final android = UpdateInfo.tryParse(text, UpdateTarget.android)!;
    expect(android.version, v('0.0.6'));
    expect(android.notes, '- Algo nuevo');
    expect((android.file!.name, android.file!.size), ('finan-0.0.6.apk', 10));
    expect(UpdateInfo.tryParse(text, UpdateTarget.windows)!.file!.size, 20);
  });

  test('a platform without a file has no update', () {
    final m = manifest();
    (m['files']! as Map).remove('windows');
    expect(UpdateInfo.tryParse(jsonEncode(m), UpdateTarget.windows), isNull);
    expect(UpdateInfo.tryParse(jsonEncode(m), UpdateTarget.android), isNotNull);
  });

  test('rejects anything that does not match the format', () {
    Map<String, Object?> withFile(Object? name, Object? size, [Object? sha256]) =>
        manifest()
          ..['files'] = {
            'android': {'name': name, 'size': size, 'sha256': sha256 ?? 'a' * 64},
          };
    final bad = <String>[
      'not json',
      '[]',
      jsonEncode(manifest()..['format'] = 'other'),
      jsonEncode(manifest()..['version'] = '0.0.6/../../x'),
      jsonEncode(manifest()..['notes'] = 3),
      jsonEncode(manifest()..['files'] = 'x'),
      jsonEncode(withFile('../finan.apk', 10)),
      jsonEncode(withFile('a/b.apk', 10)),
      jsonEncode(withFile('finan.exe', 10)),
      jsonEncode(withFile('https://x.com/a.apk', 10)),
      jsonEncode(withFile('finan.apk', 0)),
      jsonEncode(withFile('finan.apk', 1.5)),
      jsonEncode(withFile('finan.apk', UpdateInfo.maxFileBytes + 1)),
      jsonEncode(withFile('finan.apk', 10, 'abc')),
      jsonEncode(withFile('finan.apk', 10, 3)),
    ];
    for (final text in bad) {
      expect(UpdateInfo.tryParse(text, UpdateTarget.android), isNull, reason: text);
    }
  });

  test('cuts notes that are too long', () {
    final info = UpdateInfo.tryParse(
      jsonEncode(manifest()..['notes'] = 'x' * 10000),
      UpdateTarget.android,
    )!;
    expect(info.notes.length, UpdateInfo.maxNotesLength);
  });
}
