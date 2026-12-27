import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

/// Creates the key that signs updates, once: `dart run tool/make_update_key.dart <file>`.
///
/// The file is secret: keep it out of the repository and with a backup. Only
/// the public key is printed, for `lib/features/update/data/update_public_key.dart`.
///
/// Only the owner can read the file. On Windows it takes the permissions of its
/// folder, so choose one inside the user's profile. [restrict] is for tests.
Future<void> main(
  List<String> args, {
  Future<void> Function(File file) restrict = _ownerOnly,
}) async {
  if (args.length != 1 || File(args.single).existsSync()) {
    stderr.writeln('Usage: <new file>. An existing key is never replaced.');
    exitCode = 64;
    return;
  }
  final pair = await Ed25519().newKeyPair();
  final file = File(args.single)..createSync(exclusive: true);
  try {
    // While it is still empty: the key is never readable by others.
    await restrict(file);
  } on IOException catch (e) {
    file.deleteSync();
    stderr.writeln('Could not make the file private, so no key was created: $e');
    exitCode = 73;
    return;
  }
  file.writeAsStringSync(base64Encode(await pair.extractPrivateKeyBytes()));
  stdout.writeln(base64Encode((await pair.extractPublicKey()).bytes));
}

Future<void> _ownerOnly(File file) async {
  if (Platform.isWindows) return;
  final result = await Process.run('chmod', ['600', file.absolute.path]);
  if (result.exitCode != 0) {
    throw FileSystemException('chmod failed: ${result.stderr}', file.path);
  }
}
