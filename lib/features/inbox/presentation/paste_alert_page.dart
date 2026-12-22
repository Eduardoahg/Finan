import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/navigation/pop_or_go.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/image_text_reader.dart';
import '../domain/inbox_repository.dart';
import '../domain/readers/alert_reader.dart';
import '../providers.dart';
import 'paste_alert_args.dart';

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
  var _fromImage = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _reader = ref.read(imageTextReaderProvider);
    final args = widget.args;
    if (args != null) _applyArgs(args, ask: false);
  }

  @override
  void didUpdateWidget(PasteAlertPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final args = widget.args;
    if (args != null && args != oldWidget.args) _applyArgs(args, ask: true);
  }

  @override
  void dispose() {
    _text.dispose();
    unawaited(_reader.release());
    super.dispose();
  }

  /// Puts what was shared into the field. With [ask] and text already typed it
  /// leaves the field alone, until the page asks before replacing it.
  void _applyArgs(PasteAlertArgs args, {required bool ask}) {
    if (ask && _text.text.isNotEmpty) return;
    switch (args) {
      case PasteAlertTextArgs(:final text):
        _fill(text, fromImage: false);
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

  Future<void> _readSharedImage() async {
    if (!mounted) return;
    setState(() => _reading = true);
    final r = await ref.read(shareInboxProvider).readSharedImage();
    if (!mounted) return;
    setState(() {
      _reading = false;
      switch (r) {
        case Ok(:final value) when value.trim().isNotEmpty:
          _fill(value, fromImage: true);
        case Ok():
          _notice = context.l10n.inboxShareNoText;
        case Err(failure: ImageTextFailure(reason: ImageTextError.noText)):
          _notice = context.l10n.inboxShareNoText;
        case Err():
          _notice = context.l10n.inboxError;
      }
    });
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
