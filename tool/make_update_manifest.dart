import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:finan_app/features/update/data/update_public_key.dart';
import 'package:finan_app/features/update/data/update_signature.dart';
import 'package:finan_app/features/update/domain/update_manifest.dart';

/// Writes `finan-update.json`, which the app reads to find a new version.
///
/// dart run tool/make_update_manifest.dart --notes notes.md --key file
///   [--android x.apk] [--windows x.exe]
///
/// The version comes from `pubspec.yaml`. A platform without a file gets no
/// notice. `--key` is the private key of `tool/make_update_key.dart`: nothing is
/// written if it is not the one the app trusts ([publicKey]). The manifest is
/// written to `build/finan-update.json`.
Future<void> main(List<String> args, {String publicKey = updatePublicKey}) async {
  final options = <String, String>{};
  for (var i = 0; i + 1 < args.length; i += 2) {
    options[args[i]] = args[i + 1];
  }
  final notes = options['--notes'];
  final key = options['--key'];
  final files = {
    for (final platform in const ['android', 'windows'])
      if (options['--$platform'] case final path?)
        platform: {
          'name': File(path).uri.pathSegments.last,
          'size': File(path).lengthSync(),
          'sha256': await _sha256(File(path)),
        },
  };
  if (args.length.isOdd || notes == null || key == null || files.isEmpty) {
    stderr.writeln('Usage: --notes <file> --key <file> [--android <apk>] [--windows <exe>]');
    exitCode = 64;
    return;
  }
  final version = RegExp(
    r'^version: (\d+\.\d+\.\d+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
  final manifest = <String, Object?>{
    'format': 'finan-update',
    'version': version,
    'notes': File(notes).readAsStringSync().trim(),
    'files': files,
  };
  final pair = await Ed25519().newKeyPairFromSeed(
    base64Decode(File(key).readAsStringSync().trim()),
  );
  final signature = await Ed25519().sign(updateSignedBytes(manifest)!, keyPair: pair);
  manifest['signature'] = base64Encode(signature.bytes);
  final text = const JsonEncoder.withIndent('  ').convert(manifest);
  if (!await isSignedUpdate(text, publicKey)) {
    stderr.writeln('This key is not the one the app trusts. Nothing was written.');
    exitCode = 65;
    return;
  }
  final out = File('build/finan-update.json')..parent.createSync(recursive: true);
  out.writeAsStringSync(text);
  stdout.writeln('${out.path}: $version, ${files.keys.join(' + ')}');
}

Future<String> _sha256(File file) async {
  final sink = Sha256().newHashSink();
  await file.openRead().forEach(sink.add);
  sink.close();
  return (await sink.hash()).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
