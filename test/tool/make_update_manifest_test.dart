import 'dart:io';

import 'package:finan_app/core/app_version.dart';
import 'package:finan_app/features/update/domain/update_info.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/make_update_manifest.dart' as tool;

void main() {
  test('writes a manifest that the app accepts', () async {
    final temp = await Directory.systemTemp.createTemp('finan_manifest');
    addTearDown(() => temp.delete(recursive: true));
    final apk = File('${temp.path}/finan-$appVersion.apk')..writeAsBytesSync([1, 2, 3]);
    final notes = File('${temp.path}/notes.md')..writeAsStringSync('- Uno\n');

    tool.main(['--notes', notes.path, '--android', apk.path]);

    final text = File('build/finan-update.json').readAsStringSync();
    final info = UpdateInfo.tryParse(text, UpdateTarget.android)!;
    expect(info.version.toString(), appVersion);
    expect(info.notes, '- Uno');
    expect((info.file!.name, info.file!.size), ('finan-$appVersion.apk', 3));
    expect(UpdateInfo.tryParse(text, UpdateTarget.windows), isNull);
  });
}
