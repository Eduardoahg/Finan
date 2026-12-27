import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/release_version.dart';
import '../domain/update_info.dart';
import '../domain/update_repository.dart';
import 'update_signature.dart';

/// Updates from the public releases repository (Android and Windows).
///
/// Addresses are always built here from [base]; the manifest only gives a
/// version and a file name, both checked by [UpdateInfo.tryParse]. The manifest
/// must carry the signature of [publicKey] and the installer the hash in it.
class IoUpdateRepository implements UpdateRepository {
  IoUpdateRepository({
    required this.base,
    required this.current,
    required this.target,
    required this.installer,
    required this.directory,
    required this.publicKey,
  });

  static const int maxManifestBytes = 64 * 1024;
  static const int _maxRedirects = 5;
  static const Duration _connectTimeout = Duration(seconds: 10);

  /// Longest silence allowed in the middle of an answer.
  static const Duration _idleTimeout = Duration(seconds: 30);

  /// `https://github.com/<owner>/<repo>/releases`.
  final Uri base;
  final ReleaseVersion current;
  final UpdateTarget target;
  final PlatformInstaller installer;

  /// Where installers are downloaded to (a cache directory).
  final Future<Directory> Function() directory;

  /// Ed25519, base64.
  final String publicKey;

  Uri _url(List<String> path) => base.replace(pathSegments: [...base.pathSegments, ...path]);

  @override
  Future<Result<UpdateInfo?>> check() => _guard('update check', () async {
    final client = _client();
    try {
      final response = await _get(client, _url(['latest', 'download', 'finan-update.json']));
      // Nothing published yet.
      if (response.statusCode == HttpStatus.notFound) return const Ok(null);
      _requireOk(response);
      final bytes = <int>[];
      await for (final chunk in response.timeout(_idleTimeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxManifestBytes) throw const FormatException('manifest too big');
      }
      final text = utf8.decode(bytes);
      if (!await isSignedUpdate(text, publicKey)) throw const FormatException('bad signature');
      final info = UpdateInfo.tryParse(text, target);
      if (info == null) {
        // Valid, but without a file for this platform: nothing to offer.
        final other = UpdateTarget.values.any((t) => UpdateInfo.tryParse(text, t) != null);
        return other ? const Ok(null) : const Err(UpdateFailure());
      }
      return Ok(info.version > current ? info : null);
    } finally {
      client.close(force: true);
    }
  });

  @override
  Future<bool> canInstall() => installer.canInstall();

  @override
  Future<void> openPermissionSettings() => installer.openPermissionSettings();

  @override
  Future<Result<InstallOutcome>> install(
    UpdateInfo info, {
    void Function(int percent)? onProgress,
    Future<void>? cancel,
  }) => _guard('update install', () async {
    final remote = info.file;
    if (remote == null) return const Err(UpdateFailure());
    final dir = Directory('${(await directory()).path}${Platform.pathSeparator}finan_update');
    // Leftovers of an earlier update.
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}${Platform.pathSeparator}${remote.name}');
    var complete = false;
    try {
      complete = await _download(
        _url(['download', 'v${info.version}', remote.name]),
        file,
        remote,
        onProgress,
        cancel,
      );
      if (!complete) return const Ok(InstallOutcome.cancelled);
    } finally {
      if (!complete && file.existsSync()) await file.delete();
    }
    return Ok(await installer.install(file.path));
  });

  /// Returns false if [cancel] completed first. Throws unless the file has
  /// exactly the size and the hash of [remote].
  Future<bool> _download(
    Uri url,
    File file,
    UpdateFile remote,
    void Function(int percent)? onProgress,
    Future<void>? cancel,
  ) async {
    final size = remote.size;
    final hash = Sha256().newHashSink();
    final client = _client();
    var cancelled = false;
    unawaited(
      cancel?.then((_) {
        cancelled = true;
        client.close(force: true);
      }),
    );
    RandomAccessFile? out;
    try {
      // Lets a cancellation that already happened take effect.
      await Future<void>.value();
      if (cancelled) return false;
      final response = await _get(client, url);
      _requireOk(response);
      out = await file.open(mode: FileMode.writeOnly);
      var received = 0;
      var percent = 0;
      await for (final chunk in response.timeout(_idleTimeout)) {
        if (cancelled) return false;
        received += chunk.length;
        if (received > size) throw const FormatException('installer too big');
        hash.add(chunk);
        await out.writeFrom(chunk);
        final now = received * 100 ~/ size;
        if (now > percent) onProgress?.call(percent = now);
      }
      if (cancelled) return false;
      if (received != size) throw const FormatException('installer incomplete');
      hash.close();
      final digest = (await hash.hash()).bytes;
      final hex = digest.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      if (hex != remote.sha256) throw const FormatException('installer changed');
      return true;
    } on Object {
      // Closing the client breaks the transfer: that is not a failure.
      if (cancelled) return false;
      rethrow;
    } finally {
      await out?.close();
      client.close(force: true);
    }
  }

  HttpClient _client() => HttpClient()..connectionTimeout = _connectTimeout;

  /// GET that follows redirects by itself, to check the protocol of each one.
  Future<HttpClientResponse> _get(HttpClient client, Uri url) async {
    var next = url;
    for (var i = 0; i <= _maxRedirects; i++) {
      if (next.scheme != base.scheme) throw const FormatException('protocol not allowed');
      final request = await client.getUrl(next);
      request.followRedirects = false;
      final response = await request.close().timeout(_idleTimeout);
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (!response.isRedirect || location == null) return response;
      await response.drain<void>();
      next = next.resolve(location);
    }
    throw const FormatException('too many redirects');
  }

  static void _requireOk(HttpClientResponse response) {
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('status ${response.statusCode}');
    }
  }

  Future<Result<T>> _guard<T>(String operation, Future<Result<T>> Function() body) async {
    try {
      return await body();
    } on Object catch (e, st) {
      if (e is SocketException ||
          e is HttpException ||
          e is TimeoutException ||
          e is TlsException) {
        AppLogger.info('$operation: network');
        return const Err(NetworkFailure());
      }
      AppLogger.error('$operation failed', e, st);
      return Err(e is UpdateRejected ? const UpdateFailure.rejected() : const UpdateFailure());
    }
  }
}
