import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/make_update_key.dart' as tool;

void main() {
  late Directory temp;
  late File key;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('finan_key');
    key = File('${temp.path}/key');
  });
  tearDown(() {
    exitCode = 0;
    temp.deleteSync(recursive: true);
  });

  test('restricts the file while it is still empty, then writes the key', () async {
    int? sizeWhenRestricted;
    await tool.main([key.path], restrict: (file) async => sizeWhenRestricted = file.lengthSync());

    expect(exitCode, 0);
    expect(sizeWhenRestricted, 0);
    final seed = base64Decode(key.readAsStringSync());
    expect(seed, hasLength(32));
    await Ed25519().newKeyPairFromSeed(seed);
  });

  test('writes no key when the file cannot be restricted', () async {
    await tool.main([key.path], restrict: (_) async => throw const FileSystemException('no'));

    expect(exitCode, 73);
    expect(key.existsSync(), isFalse);
  });

  test('never replaces an existing key', () async {
    key.writeAsStringSync('old');
    await tool.main([key.path]);

    expect(exitCode, 64);
    expect(key.readAsStringSync(), 'old');
  });

  test('only the owner can read it', () async {
    await tool.main([key.path]);

    expect(key.statSync().mode & 0x1FF, 0x180); // 0600
  }, skip: Platform.isWindows ? 'Windows uses the permissions of the folder' : false);
}
