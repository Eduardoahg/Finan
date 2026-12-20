import 'dart:convert';
import 'dart:js_interop';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/release_version.dart';
import '../domain/update_info.dart';
import '../domain/update_repository.dart';

@JS('fetch')
external JSPromise<_Response> _fetch(JSString url);

extension type _Response._(JSObject _) implements JSObject {
  external bool get ok;
  external JSPromise<JSString> text();
}

@JS('location.reload')
external void _reload();

UpdateRepository createUpdateRepository(ReleaseVersion current) => _WebUpdateRepository(current);

/// The page is always the one the server has: a newer `version.json` (written
/// by `flutter build web`) only means this tab is old.
class _WebUpdateRepository implements UpdateRepository {
  _WebUpdateRepository(this._current);

  static const Duration _timeout = Duration(seconds: 30);

  final ReleaseVersion _current;

  @override
  Future<Result<UpdateInfo?>> check() async {
    try {
      // The parameter skips the browser's cache.
      final url = 'version.json?t=${DateTime.now().millisecondsSinceEpoch}';
      final response = await _fetch(url.toJS).toDart.timeout(_timeout);
      if (!response.ok) return const Err(NetworkFailure());
      final json = jsonDecode((await response.text().toDart.timeout(_timeout)).toDart);
      if (json case {'version': final String text}) {
        final version = ReleaseVersion.tryParse(text);
        if (version != null) {
          return Ok(version > _current ? UpdateInfo(version: version, notes: '') : null);
        }
      }
      return const Err(UpdateFailure());
    } on Object {
      AppLogger.info('update check: network');
      return const Err(NetworkFailure());
    }
  }

  @override
  Future<bool> canInstall() async => true;

  @override
  Future<void> openPermissionSettings() async {}

  @override
  Future<Result<InstallOutcome>> install(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
    Future<void>? cancel,
  }) async {
    _reload();
    return const Ok(InstallOutcome.started);
  }
}
