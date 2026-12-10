import 'package:file_saver/file_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../domain/backup_models.dart';
import '../providers.dart';
import 'file_io.dart';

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
          builder: (_) => _ImportPreviewDialog(summary: summary),
        );
        if (confirmed != true || !mounted) return;
        final result = await service.import(text);
        if (!mounted) return;
        switch (result) {
          case Ok(value: final s):
            showMessage(context, 'Importado: ${s.inserted} nuevos, ${s.updated} actualizados');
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

class _ImportPreviewDialog extends StatelessWidget {
  const _ImportPreviewDialog({required this.summary});
  final ImportSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rows = summary.tables.entries.where((e) => e.value.total > 0).toList();
    return AlertDialog(
      title: const Text('¿Importar este respaldo?'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              summary.mode == ImportMode.restore
                  ? 'Este dispositivo no tiene datos: se restaurará el respaldo tal cual.'
                  : 'Se combinará con tus datos. Si un registro existe en ambos lados, '
                        'se conserva la versión editada más recientemente.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: Insets.lg),
            for (final e in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(kBackupTableLabels[e.key] ?? e.key)),
                    Text(
                      '${e.value.inserted} nuevos · ${e.value.updated} act. · ${e.value.skipped} sin cambios',
                      style: text.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Importar')),
      ],
    );
  }
}
