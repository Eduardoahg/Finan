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
import '../../loans/providers.dart';
import '../providers.dart';
import 'file_io.dart';
import 'import_preview_dialog.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _busy = false;

  Future<void> _guard(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _stamp => LocalDates.format(DateTime.now());

  Future<void> _exportJson() => _guard(() async {
    final json = await ref.read(jsonBackupServiceProvider).exportJson();
    final saved = await FileIo.saveText(
      name: 'finan-respaldo-$_stamp',
      extension: 'json',
      text: json,
      mimeType: MimeType.json,
    );
    if (mounted && saved) showMessage(context, 'Respaldo guardado');
  });

  Future<void> _exportCsv() => _guard(() async {
    final csv = await ref.read(csvServiceProvider).exportTransactions();
    final saved = await FileIo.saveText(
      name: 'finan-movimientos-$_stamp',
      extension: 'csv',
      text: csv,
      mimeType: MimeType.csv,
    );
    if (mounted && saved) showMessage(context, 'CSV guardado');
  });

  Future<void> _importJson() => _guard(() async {
    final text = await FileIo.pickText(['json']);
    if (text == null || !mounted) return;
    final service = ref.read(jsonBackupServiceProvider);
    final preview = await service.preview(text);
    if (!mounted) return;
    switch (preview) {
      case Err(:final failure):
        handleFailure(context, failure);
      case Ok(value: final summary):
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => ImportPreviewDialog(summary: summary),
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
    Widget action(IconData icon, String title, String subtitle, VoidCallback onTap) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      enabled: !_busy,
      onTap: onTap,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Respaldo e importación')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(),
                const SectionLabel('Exportar'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      action(
                        Icons.data_object,
                        'Respaldo completo (JSON)',
                        'Todo: cuentas, movimientos, categorías, tasas y preferencias',
                        _exportJson,
                      ),
                      const Divider(indent: 56),
                      action(
                        Icons.table_view_outlined,
                        'Movimientos (CSV)',
                        'Para Excel u hojas de cálculo',
                        _exportCsv,
                      ),
                    ],
                  ),
                ),
                const SectionLabel('Importar'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      action(
                        Icons.restore,
                        'Restaurar respaldo (JSON)',
                        'Verás un resumen antes de aplicar cambios',
                        _importJson,
                      ),
                      const Divider(indent: 56),
                      action(
                        Icons.upload_file_outlined,
                        'Extracto bancario (CSV)',
                        'Asigna las columnas y revisa antes de importar',
                        () => context.push(Routes.csvImport),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Text(
                  'Los respaldos no están cifrados: guárdalos en un lugar seguro. '
                  'El respaldo cifrado llegará con la sincronización.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
