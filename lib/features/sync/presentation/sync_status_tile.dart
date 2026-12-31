import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../l10n/l10n.dart';
import '../domain/sync_status.dart';
import '../providers.dart';

/// Sync state in Más > Cuenta and in the sidebar (spec §5.5): changes the server refused,
/// changes waiting for upload, when the last sync ended, and "Sincronizar
/// ahora". The icon and the text carry the meaning, not the color.
class SyncStatusTile extends ConsumerStatefulWidget {
  const SyncStatusTile({super.key, this.compact = false});

  /// One line that syncs when tapped, for the sidebar.
  final bool compact;

  @override
  ConsumerState<SyncStatusTile> createState() => _SyncStatusTileState();
}

class _SyncStatusTileState extends ConsumerState<SyncStatusTile> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Refreshes "hace X min" while the page is open.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final status = ref.watch(syncStatusProvider).value ?? const SyncStatus();
    final nowMs = ref.watch(clockProvider).deviceUtcMs();
    final synced = status.lastSuccess == null
        ? l10n.syncNever
        : l10n.syncLastSuccess(_when(context, status.lastSuccess!, nowMs));

    final (IconData icon, Color color, String title) = switch (status) {
      SyncStatus(rejected: final n) when n > 0 => (
        Icons.error_outline,
        colors.warning,
        l10n.syncRejected(n),
      ),
      SyncStatus(pending: final n) when n > 0 => (
        Icons.cloud_upload_outlined,
        colors.transfer,
        l10n.syncPending(n),
      ),
      _ => (Icons.cloud_done_outlined, colors.income, synced),
    };
    final details = [
      if (status.rejected > 0 && status.pending > 0) l10n.syncPending(status.pending),
      if (title != synced) synced,
      if (status.running) l10n.syncRunning,
    ];

    if (widget.compact) {
      return Tooltip(
        message: l10n.syncNow,
        child: TextButton.icon(
          onPressed: status.running
              ? null
              : () => unawaited(ref.read(syncSchedulerProvider)?.syncNow()),
          icon: Icon(icon, color: color),
          label: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.only(bottom: Insets.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(icon, color: color),
              title: Text(title),
              subtitle: details.isEmpty ? null : Text(details.join('\n')),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.sm),
                child: TextButton.icon(
                  onPressed: status.running
                      ? null
                      : () => unawaited(ref.read(syncSchedulerProvider)?.syncNow()),
                  icon: status.running
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(l10n.syncNow),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _when(BuildContext context, DateTime last, int nowMs) {
    final l10n = context.l10n;
    final elapsed = Duration(milliseconds: nowMs - last.millisecondsSinceEpoch);
    if (elapsed.inMinutes < 1) return l10n.syncWhenJustNow;
    if (elapsed.inHours < 1) return l10n.syncWhenMinutes(elapsed.inMinutes);
    if (elapsed.inDays < 1) return l10n.syncWhenHours(elapsed.inHours);
    return l10n.syncWhenDate(MaterialLocalizations.of(context).formatMediumDate(last));
  }
}
