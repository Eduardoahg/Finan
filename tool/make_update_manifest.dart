import 'dart:convert';
import 'dart:io';

/// Writes `finan-update.json`, which the app reads to find a new version.
///
/// dart run tool/make_update_manifest.dart --notes notes.md [--android x.apk] [--windows x.exe]
///
/// The version comes from `pubspec.yaml`. A platform without a file gets no
/// notice. The manifest is written to `build/finan-update.json`.
void main(List<String> args) {
  final options = <String, String>{};
  for (var i = 0; i + 1 < args.length; i += 2) {
    options[args[i]] = args[i + 1];
  }
  final notes = options['--notes'];
  final files = {
    for (final platform in const ['android', 'windows'])
      if (options['--$platform'] case final path?)
        platform: {'name': File(path).uri.pathSegments.last, 'size': File(path).lengthSync()},
  };
  if (args.length.isOdd || notes == null || files.isEmpty) {
    stderr.writeln('Usage: --notes <file> [--android <apk>] [--windows <exe>]');
    exitCode = 64;
    return;
  }
  final version = RegExp(
    r'^version: (\d+\.\d+\.\d+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
  final manifest = {
    'format': 'finan-update',
    'version': version,
    'notes': File(notes).readAsStringSync().trim(),
    'files': files,
  };
  final out = File('build/finan-update.json')..parent.createSync(recursive: true);
  out.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
  stdout.writeln('${out.path}: $version, ${files.keys.join(' + ')}');
}
