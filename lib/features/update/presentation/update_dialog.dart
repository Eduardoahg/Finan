import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/update_info.dart';
import '../domain/update_repository.dart';
import '../providers.dart';

/// Offers [info] and installs it. Returns false if the dialog went away
/// without an answer: a redirect removed the page under it.
Future<bool> showUpdateDialog(BuildContext context, UpdateInfo info) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(info: info),
    ) ??
    false;

enum _Step { offer, permission, working, failed }

class UpdateDialog extends ConsumerStatefulWidget {
  const UpdateDialog({required this.info, super.key});

  final UpdateInfo info;

  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> {
  _Step _step = _Step.offer;
  double _progress = 0;
  String _error = '';
  Completer<void>? _cancel;

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  Future<void> _later() async {
    final today = LocalDates.format(ref.read(clockProvider).now());
    await ref.read(updateSnoozeStoreProvider).write(today);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _install() async {
    final repo = ref.read(updateRepositoryProvider);
    final cancel = _cancel = Completer<void>();
    setState(() {
      _step = _Step.working;
      _progress = 0;
    });
    if (!await repo.canInstall()) {
      if (mounted) setState(() => _step = _Step.permission);
      return;
    }
    if (!mounted) return;
    final result = await repo.install(
      widget.info,
      cancel: cancel.future,
      onProgress: (value) {
        // One rebuild per visible percent.
        if (mounted && (value * 100).floor() != (_progress * 100).floor()) {
          setState(() => _progress = value);
        }
      },
    );
    if (!mounted) return;
    switch (result) {
      case Ok(value: InstallOutcome.started):
        Navigator.of(context).pop(true);
      case Ok(value: InstallOutcome.cancelled):
        setState(() => _step = _Step.offer);
      case Err(:final failure):
        setState(() {
          _step = _Step.failed;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notes = widget.info.notes.trim();
    final working = _step == _Step.working;
    final downloading = working && _progress < 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !working) unawaited(_later());
      },
      child: AlertDialog(
        title: Text(l10n.updateTitle(widget.info.version.toString())),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (notes.isNotEmpty) ...[
                Text(l10n.updateNotes, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: Insets.sm),
                Text(notes),
              ],
              switch (_step) {
                _Step.offer => const SizedBox.shrink(),
                _Step.permission => _note(Text(l10n.updatePermission)),
                _Step.failed => _note(
                  Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
                _Step.working => _note(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(value: _progress),
                      const SizedBox(height: Insets.sm),
                      Text(
                        downloading
                            ? l10n.updateDownloading((_progress * 100).floor())
                            : l10n.updateInstalling,
                      ),
                    ],
                  ),
                ),
              },
            ],
          ),
        ),
        actions: working
            ? [if (downloading) TextButton(onPressed: _stop, child: Text(l10n.updateCancel))]
            : [
                TextButton(onPressed: _later, child: Text(l10n.updateLater)),
                if (_step == _Step.permission)
                  TextButton(
                    onPressed: () => ref.read(updateRepositoryProvider).openPermissionSettings(),
                    child: Text(l10n.updateOpenSettings),
                  ),
                FilledButton(
                  onPressed: _install,
                  child: Text(_step == _Step.failed ? l10n.updateRetry : l10n.updateInstall),
                ),
              ],
      ),
    );
  }

  Widget _note(Widget child) => Padding(
    padding: const EdgeInsets.only(top: Insets.lg),
    child: child,
  );
}
