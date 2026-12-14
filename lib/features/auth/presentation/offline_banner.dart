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
      onHide: () => ref.read(connectivityMonitorProvider)?.pause(),
      onPause: () => ref.read(connectivityMonitorProvider)?.pause(),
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
    final show = cloud && !online;

    // The tree shape never changes when the strip toggles, so the router and
    // the current page keep their state (form input, scroll, dialogs).
    return Column(
      children: [
        if (show) _strip(context),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: show,
            child: KeyedSubtree(key: _childKey, child: widget.child),
          ),
        ),
      ],
    );
  }

  final _childKey = GlobalKey(debugLabel: 'offline-banner-child');

  Widget _strip(BuildContext context) {
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    // Warning icon on the muted surface keeps WCAG AA in both themes, as the
    // other amber notices do; the icon and text carry the meaning, not color.
    return Semantics(
      liveRegion: true,
      child: Material(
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
    );
  }
}
