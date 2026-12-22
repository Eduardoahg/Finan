import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../domain/image_text_reader.dart';

/// Picks the reader for this platform (web build).
ImageTextReader createImageTextReader() => TesseractImageTextReader();

/// [ImageTextReader] over Tesseract.js, bundled in `web/ocr/` (see its
/// README). Everything runs in the browser: the script, the worker, the WASM
/// core and the `spa`/`eng` data come from this site, and the data is kept in
/// the browser cache (IndexedDB) after the first read. Neither the image nor
/// the text is logged.
///
/// The script is added to the page the first time someone reads an image; the
/// worker is reused between reads and ended by [release].
final class TesseractImageTextReader extends ImageTextReader {
  /// How long loading the script, the worker and the language data may take.
  static const Duration _loadTimeout = Duration(minutes: 2);

  Future<bool>? _script;
  Future<_Worker>? _worker;

  @override
  bool get supported => true;

  @override
  Future<Result<String>> read(Uint8List bytes) async {
    if (bytes.isEmpty) return const Err(ImageTextFailure(ImageTextError.unreadable));
    if (bytes.length > kMaxImageBytes) return const Err(ImageTextFailure(ImageTextError.tooLarge));

    final pending = _ensureWorker();
    final _Worker worker;
    try {
      worker = await pending.timeout(_loadTimeout);
    } on Object catch (e) {
      // Script, worker, core or language data could not be fetched.
      AppLogger.warning('ocr web load failed (${e.runtimeType})');
      if (identical(_worker, pending)) _worker = null;
      // A load that ends after the timeout must not leave a worker running.
      unawaited(pending.then((w) => w.terminate().toDart, onError: (Object _) => null));
      return const Err(ImageTextFailure(ImageTextError.needsConnection));
    }

    try {
      final blob = _Blob(<JSAny>[bytes.toJS].toJS);
      final result = await worker.recognize(blob).toDart;
      final text = result.data.text ?? '';
      if (text.trim().isEmpty) return const Err(ImageTextFailure(ImageTextError.noText));
      return Ok(text);
    } on Object catch (e) {
      AppLogger.warning('ocr web recognize failed (${e.runtimeType})');
      return const Err(ImageTextFailure(ImageTextError.unreadable));
    }
  }

  @override
  Future<void> release() async {
    final pending = _worker;
    _worker = null;
    if (pending == null) return;
    try {
      final worker = await pending;
      await worker.terminate().toDart;
    } on Object {
      // The worker never started; nothing to end.
    }
  }

  Future<_Worker> _ensureWorker() => _worker ??= _createWorker();

  Future<_Worker> _createWorker() async {
    final base = Uri.parse(_document.baseURI).resolve('ocr/').toString();
    if (!await _loadScript('${base}tesseract.min.js')) {
      throw StateError('tesseract script not loaded');
    }
    final tesseract = _tesseract;
    if (tesseract == null) throw StateError('Tesseract missing');
    // Tesseract.js 7.0.0 never settles `createWorker` when the language data
    // fails to load; its error handler is the only signal, so it ends the wait.
    final loadFailed = Completer<_Worker>();
    var creating = true;
    final options = _WorkerOptions(
      workerPath: '${base}worker.min.js',
      corePath: base,
      langPath: base,
      workerBlobURL: false,
      cacheMethod: 'write',
      // Also keeps Tesseract.js from rethrowing worker errors as uncaught.
      errorHandler: ((JSAny? _) {
        if (creating && !loadFailed.isCompleted) {
          loadFailed.completeError(StateError('tesseract load failed'));
        }
      }).toJS,
    );
    final created = tesseract
        .createWorker(<JSString>['spa'.toJS, 'eng'.toJS].toJS, _oemLstmOnly, options)
        .toDart;
    try {
      return await Future.any([created, loadFailed.future]);
    } finally {
      creating = false;
    }
  }

  /// Adds the `<script>` once; a failed load is retried on the next read.
  Future<bool> _loadScript(String src) {
    if (_tesseract != null) return Future.value(true);
    return _script ??= () async {
      final done = Completer<bool>();
      final script = _document.createElement('script')
        ..src = src
        ..onload = ((JSAny? _) => done.complete(true)).toJS
        ..onerror = ((JSAny? _) => done.complete(false)).toJS;
      _document.head.appendChild(script);
      final ok = await done.future;
      if (!ok) {
        script.remove();
        _script = null;
      }
      return ok;
    }();
  }
}

/// `OEM.LSTM_ONLY`: only the LSTM cores are bundled.
const int _oemLstmOnly = 1;

@JS('document')
external _Document get _document;

@JS('Tesseract')
external _Tesseract? get _tesseract;

extension type _Document._(JSObject _) implements JSObject {
  external String get baseURI;
  external _Element get head;
  external _Script createElement(String tag);
}

extension type _Element._(JSObject _) implements JSObject {
  external JSObject appendChild(JSObject child);
  external void remove();
}

extension type _Script._(JSObject _) implements _Element {
  external set src(String value);
  external set onload(JSFunction value);
  external set onerror(JSFunction value);
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts);
}

extension type _WorkerOptions._(JSObject _) implements JSObject {
  external factory _WorkerOptions({
    String workerPath,
    String corePath,
    String langPath,
    bool workerBlobURL,
    String cacheMethod,
    JSFunction errorHandler,
  });
}

extension type _Tesseract._(JSObject _) implements JSObject {
  external JSPromise<_Worker> createWorker(JSArray<JSString> langs, int oem, _WorkerOptions options);
}

extension type _Worker._(JSObject _) implements JSObject {
  external JSPromise<_RecognizeResult> recognize(JSObject image);
  external JSPromise<JSAny?> terminate();
}

extension type _RecognizeResult._(JSObject _) implements JSObject {
  external _Page get data;
}

extension type _Page._(JSObject _) implements JSObject {
  external String? get text;
}
