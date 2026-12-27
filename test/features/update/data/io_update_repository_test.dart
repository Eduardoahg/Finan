import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/update/data/io_update_repository.dart';
import 'package:finan_app/features/update/domain/release_version.dart';
import 'package:finan_app/features/update/domain/update_info.dart';
import 'package:finan_app/features/update/domain/update_manifest.dart';
import 'package:finan_app/features/update/domain/update_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Installer implements PlatformInstaller {
  final installed = <String>[];

  @override
  Future<bool> canInstall() async => true;

  @override
  Future<void> openPermissionSettings() async {}

  @override
  Future<InstallOutcome> install(String path) async {
    installed.add(path);
    return InstallOutcome.started;
  }
}

/// A real server on this machine, in the place of GitHub.
void main() {
  late HttpServer server;
  late Directory temp;
  late _Installer installer;
  late IoUpdateRepository repo;
  final bytes = List<int>.generate(50000, (i) => i % 251);
  var body = bytes;
  var manifestStatus = 200;
  String? redirect;

  late SimpleKeyPair key;

  Future<String> manifest(String version, {SimpleKeyPair? by}) async {
    final digest = (await Sha256().hash(bytes)).bytes;
    final json = <String, Object?>{
      'format': 'finan-update',
      'version': version,
      'notes': 'n',
      'files': {
        'android': {
          'name': 'finan-$version.apk',
          'size': bytes.length,
          'sha256': digest.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
        },
      },
    };
    final signature = await Ed25519().sign(updateSignedBytes(json)!, keyPair: by ?? key);
    return jsonEncode({...json, 'signature': base64Encode(signature.bytes)});
  }

  var served = '';

  setUp(() async {
    body = bytes;
    manifestStatus = 200;
    redirect = null;
    key = await Ed25519().newKeyPair();
    served = await manifest('0.0.6');
    temp = await Directory.systemTemp.createTemp('finan_update_test');
    installer = _Installer();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = Uri.parse('http://127.0.0.1:${server.port}/releases');
    server.listen((request) async {
      final response = request.response;
      switch (request.uri.path) {
        case '/releases/latest/download/finan-update.json':
          response.statusCode = manifestStatus;
          response.write(served);
        case '/releases/download/v0.0.6/finan-0.0.6.apk':
          await response.redirect(Uri.parse(redirect ?? 'http://127.0.0.1:${server.port}/cdn'));
          return;
        case '/cdn':
          response.add(body);
        default:
          response.statusCode = 404;
      }
      await response.close();
    });
    repo = IoUpdateRepository(
      base: base,
      current: ReleaseVersion.tryParse('0.0.5')!,
      target: UpdateTarget.android,
      installer: installer,
      directory: () async => temp,
      publicKey: base64Encode((await key.extractPublicKey()).bytes),
    );
  });

  tearDown(() async {
    await server.close(force: true);
    await temp.delete(recursive: true);
  });

  Future<UpdateInfo> newer() async => (await repo.check()).valueOrNull!;

  test('finds a newer version only', () async {
    expect((await newer()).version.toString(), '0.0.6');
    for (final version in ['0.0.5', '0.0.4']) {
      served = await manifest(version);
      final result = await repo.check();
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isNull, reason: version);
    }
  });

  test('nothing published yet is not an error; a server error and no connection are', () async {
    manifestStatus = 404;
    expect((await repo.check()).isOk, isTrue);
    manifestStatus = 500;
    expect((await repo.check() as Err).failure, isA<NetworkFailure>());
    await server.close(force: true);
    expect((await repo.check() as Err).failure, isA<NetworkFailure>());
  });

  test('a manifest that is not valid or is huge is a failure', () async {
    served = '<html>';
    expect((await repo.check()).isOk, isFalse);
    served = ' ' * (IoUpdateRepository.maxManifestBytes + 1);
    expect((await repo.check()).isOk, isFalse);
  });

  test('downloads through the redirect, reports progress and installs', () async {
    final info = await newer();
    final progress = <int>[];
    final result = await repo.install(info, onProgress: progress.add);
    expect(result.valueOrNull, InstallOutcome.started);
    expect(await File(installer.installed.single).readAsBytes(), bytes);
    expect(installer.installed.single, endsWith('finan-0.0.6.apk'));
    expect(progress.last, 100);
    expect(progress.toSet(), hasLength(progress.length));
  });

  test('never installs a file of another size', () async {
    final info = await newer();
    for (final wrong in [
      bytes.sublist(1),
      [...bytes, 0],
    ]) {
      body = wrong;
      expect((await repo.install(info)).isOk, isFalse);
    }
    expect(installer.installed, isEmpty);
    expect(temp.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('refuses a manifest that is not signed by the key or was changed', () async {
    final signed = served;
    final other = await Ed25519().newKeyPair();
    for (final bad in [
      jsonEncode((jsonDecode(signed) as Map)..remove('signature')),
      jsonEncode((jsonDecode(signed) as Map)..['signature'] = 'AAAA'),
      jsonEncode((jsonDecode(signed) as Map)..['signature'] = 'not base64'),
      await manifest('0.0.6', by: other),
      signed.replaceFirst('"version":"0.0.6"', '"version":"0.0.7"'),
      signed.replaceFirst('"notes":"n"', '"notes":"otra"'),
      signed.replaceFirst('"size":50000', '"size":50001'),
    ]) {
      expect(bad, isNot(signed));
      served = bad;
      expect((await repo.check()).isOk, isFalse, reason: bad);
    }
  });

  test('never installs another file of the same size', () async {
    final info = await newer();
    body = [...bytes]..[100] ^= 1;
    expect((await repo.install(info)).isOk, isFalse);
    expect(installer.installed, isEmpty);
    expect(temp.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('refuses a redirect to another protocol', () async {
    final info = await newer();
    redirect = 'ftp://127.0.0.1/cdn';
    expect((await repo.install(info)).isOk, isFalse);
    expect(installer.installed, isEmpty);
  });

  test('cancelling stops before installing', () async {
    final info = await newer();
    final cancel = Completer<void>()..complete();
    final result = await repo.install(info, cancel: cancel.future);
    expect(result.valueOrNull, InstallOutcome.cancelled);
    expect(installer.installed, isEmpty);
  });
}
