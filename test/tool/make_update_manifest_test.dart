import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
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

    final pair = await Ed25519().newKeyPair();
    final key = File('${temp.path}/key')
      ..writeAsStringSync(base64Encode(await pair.extractPrivateKeyBytes()));
    final args = ['--notes', notes.path, '--key', key.path, '--android', apk.path];
    final out = File('build/finan-update.json');
    if (out.existsSync()) out.deleteSync();

    // Not the key of the app: nothing to publish.
    await tool.main(args);
    expect(exitCode, 65);
    exitCode = 0;
    expect(out.existsSync(), isFalse);

    await tool.main(args, publicKey: base64Encode((await pair.extractPublicKey()).bytes));

    final text = File('build/finan-update.json').readAsStringSync();
    final info = UpdateInfo.tryParse(text, UpdateTarget.android)!;
    expect(info.version.toString(), appVersion);
    expect(info.notes, '- Uno');
    expect((info.file!.name, info.file!.size), ('finan-$appVersion.apk', 3));
    expect(info.file!.sha256, '039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81');
    expect(UpdateInfo.tryParse(text, UpdateTarget.windows), isNull);
  });
}
