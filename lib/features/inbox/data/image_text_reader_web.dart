import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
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
  static const int _maxSidePx = 2400;

  Future<bool>? _script;
  Future<_Worker>? _worker;

  @override
  bool get supported => true;

  @override
  Future<Result<String>> read(Uint8List bytes) => _recognize(bytes, blocks: false, (page) {
    final text = page.text ?? '';
    if (text.trim().isEmpty) return const Err(ImageTextFailure(ImageTextError.noText));
    return Ok(text);
  });

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) =>
      _recognize(bytes, blocks: true, (page) {
        final lines = [
          for (final block in page.blocks?.toDart ?? const <_Block>[])
            for (final paragraph in block.paragraphs.toDart)
              for (final line in paragraph.lines.toDart) line.toTextLine(),
        ];
        if (lines.every((l) => l.text.trim().isEmpty)) {
          return const Err(ImageTextFailure(ImageTextError.noText));
        }
        return Ok(lines);
      });

  Future<Result<T>> _recognize<T>(
    Uint8List bytes,
    Result<T> Function(_Page page) use, {
    required bool blocks,
  }) async {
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
      final result = await worker
          .recognize(
            blocks ? await _upright(blob) : blob,
            JSObject(),
            _Output(text: true, blocks: blocks),
          )
          .toDart;
      return use(result.data);
    } on Object catch (e) {
      AppLogger.warning('ocr web recognize failed (${e.runtimeType})');
      return const Err(ImageTextFailure(ImageTextError.unreadable));
    }
  }

  /// A photo as a person sees it and at most [_maxSidePx] long, drawn by the
  /// browser: Tesseract.js misses the orientation of some phone photos, and
  /// reading them at full size is slow. The original when it can't be drawn.
  Future<JSObject> _upright(_Blob blob) async {
    try {
      final bitmap = await _createImageBitmap(
        blob,
        _BitmapOptions(imageOrientation: 'from-image'),
      ).toDart;
      final longer = math.max(bitmap.width, bitmap.height);
      final side = math.min(longer, _maxSidePx);
      final canvas = _document.createElement('canvas') as _Canvas
        ..width = bitmap.width * side ~/ longer
        ..height = bitmap.height * side ~/ longer;
      canvas.getContext('2d').drawImage(bitmap, 0, 0, canvas.width, canvas.height);
      bitmap.close();
      return canvas;
    } on Object catch (e) {
      AppLogger.warning('ocr web upright failed (${e.runtimeType})');
      return blob;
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
      final script = (_document.createElement('script') as _Script)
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
  external _Element createElement(String tag);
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

@JS('createImageBitmap')
external JSPromise<_ImageBitmap> _createImageBitmap(_Blob image, _BitmapOptions options);

extension type _BitmapOptions._(JSObject _) implements JSObject {
  external factory _BitmapOptions({String imageOrientation});
}

extension type _ImageBitmap._(JSObject _) implements JSObject {
  external int get width;
  external int get height;
  external void close();
}

extension type _Canvas._(JSObject _) implements _Element {
  external int width;
  external int height;
  external _CanvasContext getContext(String type);
}

extension type _CanvasContext._(JSObject _) implements JSObject {
  external void drawImage(_ImageBitmap image, int x, int y, int width, int height);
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
  external JSPromise<_Worker> createWorker(
    JSArray<JSString> langs,
    int oem,
    _WorkerOptions options,
  );
}

extension type _Worker._(JSObject _) implements JSObject {
  external JSPromise<_RecognizeResult> recognize(JSObject image, JSObject options, _Output output);
  external JSPromise<JSAny?> terminate();
}

extension type _RecognizeResult._(JSObject _) implements JSObject {
  external _Page get data;
}

extension type _Page._(JSObject _) implements JSObject {
  external String? get text;
  external JSArray<_Block>? get blocks;
}

/// Which results Tesseract.js returns; the blocks are off by default.
extension type _Output._(JSObject _) implements JSObject {
  external factory _Output({bool text, bool blocks});
}

extension type _Block._(JSObject _) implements JSObject {
  external JSArray<_Paragraph> get paragraphs;
}

extension type _Paragraph._(JSObject _) implements JSObject {
  external JSArray<_Line> get lines;
}

extension type _Line._(JSObject _) implements JSObject {
  external String get text;
  external _Box get bbox;
  external _Box get baseline;

  TextLine toTextLine() {
    final run = baseline.x1 - baseline.x0;
    return TextLine(
      text.trim(),
      left: bbox.x0,
      top: bbox.y0,
      right: bbox.x1,
      bottom: bbox.y1,
      slope: run <= 0 ? 0 : (baseline.y1 - baseline.y0) * 1000 ~/ run,
    );
  }
}

extension type _Box._(JSObject _) implements JSObject {
  external int get x0;
  external int get y0;
  external int get x1;
  external int get y1;
}
