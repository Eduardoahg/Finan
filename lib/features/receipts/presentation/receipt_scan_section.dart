import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../backup/presentation/file_io.dart';
import '../../inbox/domain/image_text_reader.dart';
import '../../inbox/providers.dart';
import '../domain/receipt_data.dart';
import '../domain/receipt_parser.dart';
import '../domain/text_rows.dart';
import '../providers.dart';

enum _Source { camera, image }

/// "Escanear factura": gets an image, reads it on the device and hands what it
/// found to the form. Neither the image nor its text is kept.
class ReceiptScanSection extends ConsumerStatefulWidget {
  const ReceiptScanSection({
    required this.accountCurrency,
    required this.baseCurrency,
    required this.onBusyChanged,
    required this.onFound,
    super.key,
  });

  final Currency accountCurrency;
  final String baseCurrency;
  final ValueChanged<bool> onBusyChanged;

  /// Fills the form; false when the user kept what was there.
  final Future<bool> Function(ReceiptData receipt) onFound;

  @override
  ConsumerState<ReceiptScanSection> createState() => _ReceiptScanSectionState();
}

class _ReceiptScanSectionState extends ConsumerState<ReceiptScanSection> {
  late final ImageTextReader _reader = ref.read(imageTextReaderProvider);
  var _busy = false;
  var _reading = false;
  var _used = false;
  String? _notice;

  @override
  void dispose() {
    if (_used) unawaited(_reader.release());
    super.dispose();
  }

  Future<void> _scan() async {
    if (_busy) return;
    final source = await _askSource();
    if (source == null || !mounted) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    widget.onBusyChanged(true);
    final notice = await _scanFrom(source);
    // Gone when the page closed or the kind changed while reading.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reading = false;
      _notice = notice;
    });
    widget.onBusyChanged(false);
  }

  Future<_Source?> _askSource() async {
    if (!ref.read(receiptCameraProvider).supported) return _Source.image;
    final l10n = context.l10n;
    return showModalBottomSheet<_Source>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.receiptTakePhoto),
              onTap: () => Navigator.pop(context, _Source.camera),
            ),
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: Text(l10n.receiptPickImage),
              onTap: () => Navigator.pop(context, _Source.image),
            ),
          ],
        ),
      ),
    );
  }

  /// What to tell the user at the end; null when there is nothing to say.
  Future<String?> _scanFrom(_Source source) async {
    final l10n = context.l10n;
    final Uint8List? bytes;
    if (source == _Source.camera) {
      switch (await ref.read(receiptCameraProvider).takePhoto()) {
        case Ok(:final value):
          bytes = value;
        case Err():
          return l10n.receiptCameraFailed;
      }
    } else {
      try {
        bytes = await ref.read(fileIoProvider).pickImageBytes();
      } on FormatException {
        return l10n.inboxOcrTooLarge;
      } on Object catch (error, stack) {
        AppLogger.error('Picking a receipt image failed', error, stack);
        return l10n.inboxOcrUnreadable;
      }
    }
    if (bytes == null || !mounted) return null;

    setState(() {
      _reading = true;
      _used = true;
    });
    final read = await _reader.readLines(bytes);
    if (!mounted) return null;
    setState(() => _reading = false);
    switch (read) {
      case Ok(:final value):
        return _hand(value);
      case Err(failure: ImageTextFailure(:final reason)):
        return switch (reason) {
          ImageTextError.tooLarge => l10n.inboxOcrTooLarge,
          ImageTextError.unreadable => l10n.inboxOcrUnreadable,
          ImageTextError.noText => l10n.receiptNothing,
          ImageTextError.noOcrLanguage => l10n.inboxOcrNoLanguage,
          ImageTextError.needsConnection => l10n.inboxOcrNeedsConnection,
        };
      case Err():
        return l10n.inboxOcrUnreadable;
    }
  }

  Future<String?> _hand(List<TextLine> lines) async {
    final l10n = context.l10n;
    final account = widget.accountCurrency;
    final receipt = ReceiptParser.parse(
      TextRows.join(lines),
      accountCurrency: account,
      baseCurrency: widget.baseCurrency,
      today: DateTime.now(),
    );
    final other = receipt.otherCurrencyCode;
    if (receipt.isEmpty && other == null) return l10n.receiptNothing;
    if (!receipt.isEmpty && !await widget.onFound(receipt)) return null;
    final missing = [
      if (receipt.amountMinor == null && other == null) l10n.receiptFieldAmount,
      if (receipt.occurredOn == null) l10n.receiptFieldDate,
      if (receipt.merchant == null) l10n.receiptFieldMerchant,
    ];
    return [
      l10n.receiptReview,
      if (other != null) l10n.receiptOtherCurrency(other, account.code),
      if (missing.isNotEmpty) l10n.receiptMissing(missing.join(', ')),
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notice = _notice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _scan,
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(l10n.receiptScan),
        ),
        if (_reading) ...[
          const SizedBox(height: Insets.md),
          const LinearProgressIndicator(),
          const SizedBox(height: Insets.xs),
          Text(l10n.receiptReading),
        ],
        if (notice != null) ...[
          const SizedBox(height: Insets.sm),
          Semantics(liveRegion: true, child: Text(notice)),
        ],
      ],
    );
  }
}

/// Asks before the receipt changes what the user already filled in.
Future<bool> confirmReceiptReplace(BuildContext context) async {
  final l10n = context.l10n;
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.receiptReplaceTitle),
      content: Text(l10n.receiptReplaceBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.receiptKeep)),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.receiptReplace),
        ),
      ],
    ),
  );
  return replace ?? false;
}
