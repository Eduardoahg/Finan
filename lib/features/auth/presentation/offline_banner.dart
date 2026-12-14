import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Shows a slim strip above [child] while the server is unreachable.
/// Re-checks connectivity when the app returns to the foreground.
class OfflineBanner extends ConsumerStatefulWidget {
  const OfflineBanner({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends ConsumerState<OfflineBanner> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(connectivityMonitorProvider)?.checkNow(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = ref.watch(cloudEnabledProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    if (!cloud || online) return widget.child;

    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        // Warning on the muted surface keeps WCAG AA in both themes, as the
        // other amber notices do.
        Material(
          color: colors.surfaceMuted,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off, size: 18, color: colors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.offlineBanner,
                      style: text.bodySmall?.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.child),
        ),
      ],
    );
  }
}
