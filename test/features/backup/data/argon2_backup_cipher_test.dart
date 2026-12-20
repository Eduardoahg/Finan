import 'dart:convert';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/backup/data/argon2_backup_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const backup = '{"format":"finan-backup","nota":"Café ☕ ñ"}';
  const password = 'una clave larga';
  // Cheap cost: the real one is checked once, below.
  const cipher = Argon2BackupCipher(memoryKib: 8, iterations: 1);

  test('opens with the same password', () async {
    final file = await cipher.encrypt(backup, password);
    expect(file, isNot(contains('finan-backup"')));
    expect((await cipher.decrypt(file, password)).valueOrNull, backup);
  });

  test('uses the agreed cost by default', () async {
    const real = Argon2BackupCipher();
    final file = await real.encrypt(backup, password);
    final kdf = (jsonDecode(file) as Map<String, dynamic>)['kdf'] as Map<String, dynamic>;
    expect((kdf['memoryKib'], kdf['iterations'], kdf['lanes']), (19456, 2, 1));
    expect((await real.decrypt(file, password)).valueOrNull, backup);
  });

  test('two files of the same backup share nothing', () async {
    final a = jsonDecode(await cipher.encrypt(backup, password)) as Map<String, dynamic>;
    final b = jsonDecode(await cipher.encrypt(backup, password)) as Map<String, dynamic>;
    expect((a['kdf'] as Map)['salt'], isNot((b['kdf'] as Map)['salt']));
    expect((a['cipher'] as Map)['nonce'], isNot((b['cipher'] as Map)['nonce']));
    expect(a['data'], isNot(b['data']));
  });

  for (final odd in [' con espacios ', 'contraseña ñandú', 'clave 😀 segura']) {
    test('takes "$odd" exactly as typed', () async {
      final file = await cipher.encrypt(backup, odd);
      expect((await cipher.decrypt(file, odd)).valueOrNull, backup);
      expect(await cipher.decrypt(file, '$odd '), isA<Err<String>>());
    });
  }

  test('a wrong password does not open it', () async {
    final file = await cipher.encrypt(backup, password);
    expect(await cipher.decrypt(file, 'otra clave larga'), isA<Err<String>>());
  });

  test('one changed byte does not open it', () async {
    final file = jsonDecode(await cipher.encrypt(backup, password)) as Map<String, dynamic>;
    final bytes = base64Decode(file['data'] as String);
    bytes[0] ^= 1;
    file['data'] = base64Encode(bytes);
    expect(await cipher.decrypt(jsonEncode(file), password), isA<Err<String>>());
  });

  test('a changed header does not open it', () async {
    final file = jsonDecode(await cipher.encrypt(backup, password)) as Map<String, dynamic>;
    final nonce = file['cipher'] as Map<String, dynamic>;
    final bytes = base64Decode(nonce['nonce'] as String);
    bytes[0] ^= 1;
    nonce['nonce'] = base64Encode(bytes);
    expect(await cipher.decrypt(jsonEncode(file), password), isA<Err<String>>());
  });

  test('files already saved keep opening', () async {
    // Written by the first version of this format. Never change it.
    const saved =
        '{"format":"finan-backup-encrypted","version":1,"kdf":{"name":"argon2id","memoryKib":19456,'
        '"iterations":2,"lanes":1,"salt":"atupxBQLpZ/7S+F+TEGpJg=="},"cipher":{"name":"aes-256-gcm",'
        '"nonce":"bks0jEnbX8Kflik8"},"data":"oXsz1LXZywbHpmkHJav6ltx3KTUiafx0z16IbVGz9Ys0waN6zFqcmn8="}';
    expect(
      (await cipher.decrypt(saved, 'clave de ejemplo')).valueOrNull,
      '{"format":"finan-backup"}',
    );
  });

  test('opens after another program rewrites the file', () async {
    final file = jsonDecode(await cipher.encrypt(backup, password)) as Map<String, dynamic>;
    final reversed = {for (final e in file.entries.toList().reversed) e.key: e.value};
    final text = const JsonEncoder.withIndent('\t').convert(reversed);
    expect((await cipher.decrypt(text, password)).valueOrNull, backup);
  });
}
