import 'package:file_saver/file_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../app_lock/presentation/confirm_pin_page.dart';
import '../../loans/providers.dart';
import '../domain/backup_models.dart';
import '../domain/encrypted_backup.dart';
import '../providers.dart';
import 'file_io.dart';
import 'import_preview_dialog.dart';
import 'let_paint.dart';
import 'new_backup_password_dialog.dart';
import 'open_backup_dialog.dart';
import 'plain_backup_dialog.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _busy = false;
  bool _encrypting = false;

  Future<void> _guard(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _encrypting = false;
        });
      }
    }
  }

  /// Shows a dialog without the busy bar moving behind it.
  Future<T> _ask<T>(Future<T> Function() dialog) async {
    setState(() => _busy = false);
    try {
      return await dialog();
    } finally {
      if (mounted) setState(() => _busy = true);
    }
  }

  String get _stamp => LocalDates.format(DateTime.now());

  Future<void> _saveBackup(String name, String text) async {
    final saved = await ref
        .read(fileIoProvider)
        .saveText(name: name, extension: 'json', text: text, mimeType: MimeType.json);
    if (mounted && saved) showMessage(context, context.l10n.backupSaved);
  }

  /// Everything leaves the app in a file: an open app is not enough.
  Future<void> _afterPin(Future<void> Function() export) async {
    if (await confirmCurrentPin(context, ref) && mounted) await export();
  }

  Future<void> _exportEncrypted() => _guard(() async {
    final password = await _ask(() => NewBackupPasswordDialog.show(context));
    if (password == null || !mounted) return;
    setState(() => _encrypting = true);
    final cipher = ref.read(backupCipherProvider);
    final json = await ref.read(jsonBackupServiceProvider).exportJson();
    await letPaint();
    final file = await cipher.encrypt(json, password);
    if (!mounted) return;
    setState(() => _encrypting = false);
    await _saveBackup('finan-respaldo-cifrado-$_stamp', file);
  });

  Future<void> _exportPlain() => _guard(() async {
    if (!await _ask(() => PlainBackupDialog.show(context)) || !mounted) return;
    final json = await ref.read(jsonBackupServiceProvider).exportJson();
    if (!mounted) return;
    await _saveBackup('finan-respaldo-$_stamp', json);
  });

  Future<void> _exportCsv() => _guard(() async {
    final csv = await ref.read(csvServiceProvider).exportTransactions();
    final saved = await ref
        .read(fileIoProvider)
        .saveText(
          name: 'finan-movimientos-$_stamp',
          extension: 'csv',
          text: csv,
          mimeType: MimeType.csv,
        );
    if (mounted && saved) showMessage(context, context.l10n.backupCsvSaved);
  });

  Future<void> _importJson() => _guard(() async {
    final file = await ref.read(fileIoProvider).pickText([
      'json',
    ], maxBytes: kMaxEncryptedBackupBytes);
    if (file == null || !mounted) return;
    final text = EncryptedBackup.looksEncrypted(file)
        ? await _ask(() => OpenBackupDialog.show(context, file))
        : file;
    if (text == null || !mounted) return;
    final service = ref.read(jsonBackupServiceProvider);
    final preview = await service.preview(text);
    if (!mounted) return;
    switch (preview) {
      case Err(:final failure):
        handleFailure(context, failure);
      case Ok(value: final summary):
        final confirmed = await _ask(
          () => showDialog<bool>(
            context: context,
            builder: (_) => ImportPreviewDialog(summary: summary),
          ),
        );
        if (confirmed != true || !mounted) return;
        final result = await service.import(text);
        if (!mounted) return;
        switch (result) {
          case Ok(value: final s):
            // Imported open-ended loans may be behind today: top them up. A
            // failure must not hide the import result; the runner retries on
            // the next foreground.
            try {
              await ref
                  .read(loanRepositoryProvider)
                  .ensureInterestOnlyInstallments(
                    today: LocalDates.format(ref.read(clockProvider).now()),
                  );
            } on Object catch (e, st) {
              AppLogger.error('interest-only top-up after import failed', e, st);
            }
            try {
              await ref
                  .read(loanRepositoryProvider)
                  .postDueCardPlanInstallments(
                    today: LocalDates.format(ref.read(clockProvider).now()),
                  );
            } on Object catch (e, st) {
              AppLogger.error('card plan auto-post after import failed', e, st);
            }
            if (!mounted) return;
            showMessage(context, importResultMessage(context.l10n, s));
          case Err(:final failure):
            handleFailure(context, failure);
        }
    }
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    Widget action(IconData icon, String title, String subtitle, VoidCallback onTap) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      enabled: !_busy,
      onTap: onTap,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_encrypting)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.sm),
                    child: Text(l10n.backupEncrypting, style: text.bodySmall),
                  ),
                SectionLabel(l10n.backupExport),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      action(
                        Icons.lock_outline,
                        l10n.backupEncrypted,
                        l10n.backupEncryptedHint,
                        () => _afterPin(_exportEncrypted),
                      ),
                      const Divider(indent: 56),
                      action(
                        Icons.data_object,
                        l10n.backupPlain,
                        l10n.backupPlainHint,
                        () => _afterPin(_exportPlain),
                      ),
                      const Divider(indent: 56),
                      action(
                        Icons.table_view_outlined,
                        l10n.backupCsv,
                        l10n.backupCsvHint,
                        () => _afterPin(_exportCsv),
                      ),
                    ],
                  ),
                ),
                SectionLabel(l10n.backupImport),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      action(
                        Icons.restore,
                        l10n.backupRestore,
                        l10n.backupRestoreHint,
                        _importJson,
                      ),
                      const Divider(indent: 56),
                      action(
                        Icons.upload_file_outlined,
                        l10n.backupStatement,
                        l10n.backupStatementHint,
                        () => context.push(Routes.csvImport),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Text(l10n.backupFooter, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
