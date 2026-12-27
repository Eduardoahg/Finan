import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

/// Creates the key that signs updates, once: `dart run tool/make_update_key.dart <file>`.
///
/// The file is secret: keep it out of the repository and with a backup. Only
/// the public key is printed, for `lib/features/update/data/update_public_key.dart`.
Future<void> main(List<String> args) async {
  if (args.length != 1 || File(args.single).existsSync()) {
    stderr.writeln('Usage: <new file>. An existing key is never replaced.');
    exitCode = 64;
    return;
  }
  final pair = await Ed25519().newKeyPair();
  File(args.single).writeAsStringSync(base64Encode(await pair.extractPrivateKeyBytes()));
  stdout.writeln(base64Encode((await pair.extractPublicKey()).bytes));
}
