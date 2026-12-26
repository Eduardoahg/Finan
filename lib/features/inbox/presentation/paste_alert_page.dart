import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/navigation/pop_or_go.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../backup/presentation/file_io.dart';
import '../domain/alert_image_text.dart';
import '../domain/image_text_reader.dart';
import '../domain/inbox_repository.dart';
import '../domain/readers/alert_reader.dart';
import '../providers.dart';
import 'paste_alert_args.dart';
import 'paste_alert_incoming.dart';

/// Paste the text of a bank alert; it is read on the device and lands in
/// the review inbox. The text itself is never stored. [args] fills the field
/// with what another app shared.
class PasteAlertPage extends ConsumerStatefulWidget {
  const PasteAlertPage({this.args, super.key});

  final PasteAlertArgs? args;

  @override
  ConsumerState<PasteAlertPage> createState() => _PasteAlertPageState();
}

class _PasteAlertPageState extends ConsumerState<PasteAlertPage> {
  final _text = TextEditingController();
  late final ImageTextReader _reader;
  var _busy = false;
  var _reading = false;
  var _picking = false;
  var _fromImage = false;
  var _sharedImageQueued = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _reader = ref.read(imageTextReaderProvider);
    final args = widget.args;
    if (args != null) _applyArgs(args);
    // A share that arrives while this page is already open.
    ref.listenManual(pasteAlertIncomingProvider, (_, incoming) {
      if (incoming != null) _applyArgs(incoming);
    });
  }

  @override
  void didUpdateWidget(PasteAlertPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final args = widget.args;
    // By identity: every share is its own object, even two images in a row.
    if (args != null && !identical(args, oldWidget.args)) _applyArgs(args);
  }

  @override
  void dispose() {
    _text.dispose();
    unawaited(_reader.release());
    super.dispose();
  }

  /// Puts what was shared into the field, asking first when text is typed.
  void _applyArgs(PasteAlertArgs args) {
    switch (args) {
      case PasteAlertTextArgs(:final text):
        if (_text.text.isEmpty) {
          setState(() => _fill(text, fromImage: false));
        } else {
          // After the frame: a dialog can't open while the tree is building.
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => unawaited(_fillAsking(text, fromImage: false)),
          );
        }
      case PasteAlertSharedImageArgs():
        // After the first frame, so the progress shows and `context` is ready.
        WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_readSharedImage()));
    }
  }

  void _fill(String text, {required bool fromImage}) {
    final cut = text.length > AlertReaders.maxInputChars
        ? text.substring(0, AlertReaders.maxInputChars)
        : text;
    _text.text = cut;
    _fromImage = fromImage;
    _notice = null;
  }

  /// Fills the field; with text already typed it asks before replacing it.
  Future<void> _fillAsking(String text, {required bool fromImage}) async {
    if (!mounted) return;
    if (_text.text.isNotEmpty) {
      final l10n = context.l10n;
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.inboxOcrReplaceTitle),
          content: Text(l10n.inboxOcrReplaceBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.inboxOcrReplaceCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.inboxOcrReplace),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    setState(() => _fill(text, fromImage: fromImage));
  }

  /// Shows the outcome of reading an image: the text, or why there is none.
  Future<void> _showReadResult(Result<List<TextLine>> r, {required bool shared}) async {
    final l10n = context.l10n;
    switch (r) {
      case Ok(:final value):
        final text = AlertImageText.compose(value);
        if (text.trim().isNotEmpty) {
          await _fillAsking(text, fromImage: true);
        } else {
          setState(() => _notice = shared ? l10n.inboxShareNoText : l10n.inboxOcrNoText);
        }
      case Err(failure: ImageTextFailure(:final reason)):
        setState(() => _notice = _messageFor(l10n, reason, shared: shared));
      case Err():
        setState(() => _notice = l10n.inboxError);
    }
  }

  String _messageFor(AppLocalizations l10n, ImageTextError reason, {required bool shared}) =>
      switch (reason) {
    ImageTextError.tooLarge => l10n.inboxOcrTooLarge,
    ImageTextError.unreadable => l10n.inboxOcrUnreadable,
    ImageTextError.noText => shared ? l10n.inboxShareNoText : l10n.inboxOcrNoText,
    ImageTextError.noOcrLanguage => l10n.inboxOcrNoLanguage,
    ImageTextError.needsConnection => l10n.inboxOcrNeedsConnection,
  };

  Future<void> _readSharedImage() async {
    if (!mounted) return;
    if (_reading || _picking) {
      // Busy with another image or the picker: read this right after, don't drop it.
      _sharedImageQueued = true;
      return;
    }
    setState(() => _reading = true);
    final r = await ref.read(shareInboxProvider).readSharedImage();
    if (!mounted) return;
    setState(() => _reading = false);
    await _showReadResult(r, shared: true);
    await _drainQueuedSharedImage();
  }

  /// Reads an image shared while busy. The first text stays; the newer image
  /// asks before replacing it.
  Future<void> _drainQueuedSharedImage() async {
    if (!_sharedImageQueued || !mounted || _reading || _picking) return;
    _sharedImageQueued = false;
    await _readSharedImage();
  }

  Future<void> _readScreenshot() async {
    if (_reading || _picking) return;
    final l10n = context.l10n;
    setState(() => _picking = true);
    final Uint8List? bytes;
    try {
      bytes = await ref.read(fileIoProvider).pickImageBytes();
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _picking = false;
        _notice = l10n.inboxOcrTooLarge;
      });
      await _drainQueuedSharedImage();
      return;
    } on Object catch (error, stack) {
      AppLogger.error('Picking an image failed', error, stack);
      if (!mounted) return;
      setState(() {
        _picking = false;
        _notice = l10n.inboxOcrUnreadable;
      });
      await _drainQueuedSharedImage();
      return;
    }
    if (!mounted) return;
    if (bytes == null) {
      setState(() => _picking = false);
      await _drainQueuedSharedImage();
      return;
    }
    setState(() {
      _picking = false;
      _reading = true;
    });
    final r = await _reader.readLines(bytes);
    if (!mounted) return;
    setState(() => _reading = false);
    await _showReadResult(r, shared: false);
    await _drainQueuedSharedImage();
  }

  Future<void> _read() async {
    setState(() => _busy = true);
    final r = await ref.read(inboxRepositoryProvider).addFromPaste(_text.text);
    if (!mounted) return;
    setState(() => _busy = false);
    final l10n = context.l10n;
    switch (r) {
      case Ok(value: Added()):
        context.popOrGo(Routes.inbox);
      case Ok(value: AlreadyPasted()):
        showMessage(context, l10n.inboxAlreadyPasted);
      case Ok(value: NoAmount()):
        showMessage(context, l10n.inboxNoAmount);
      case Err():
        showMessage(context, l10n.inboxError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxPaste)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _text,
                  minLines: 6,
                  maxLines: 14,
                  maxLength: AlertReaders.maxInputChars,
                  decoration: InputDecoration(
                    hintText: l10n.inboxPasteHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_reading) ...[
                  const SizedBox(height: Insets.md),
                  const LinearProgressIndicator(),
                  const SizedBox(height: Insets.xs),
                  Text(l10n.inboxOcrReading),
                ],
                if (_notice != null) ...[const SizedBox(height: Insets.md), Text(_notice!)],
                if (_fromImage) ...[
                  const SizedBox(height: Insets.md),
                  Text(l10n.inboxOcrCheckNumbers),
                ],
                const SizedBox(height: Insets.md),
                FilledButton(onPressed: _busy ? null : _read, child: Text(l10n.inboxRead)),
                if (_reader.supported) ...[
                  const SizedBox(height: Insets.sm),
                  OutlinedButton.icon(
                    onPressed: _reading || _picking ? null : _readScreenshot,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(l10n.inboxOcrButton),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
