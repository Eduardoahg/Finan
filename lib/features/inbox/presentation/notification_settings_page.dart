import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/notification_capture.dart';
import '../providers.dart';

/// Turns notification reading on or off and picks the apps to listen to.
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends ConsumerState<NotificationSettingsPage> {
  late final NotificationCapture _capture = ref.read(notificationCaptureProvider);
  late final AppLifecycleListener _lifecycle;

  CaptureStatus? _status;

  /// Loaded once per visit: the list carries every icon (1-2 MB).
  List<LaunchableApp>? _apps;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
    _capture.listLaunchableApps().then((apps) {
      if (mounted) setState(() => _apps = apps);
    }).ignore();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final status = await _capture.status();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _save({required bool enabled, required Set<String> packages}) async {
    await _capture.setConfig(enabled: enabled, packages: packages);
    await _refresh();
  }

  Future<void> _toggle(CaptureStatus status, {required bool on}) async {
    await _save(enabled: on, packages: status.packages);
    if (on) return;
    await _capture.clear();
    if (!mounted) return;
    final l10n = context.l10n;
    showMessage(
      context,
      l10n.inboxNotifTurnedOff,
      action: SnackBarAction(
        label: l10n.inboxNotifOpenAndroid,
        onPressed: _capture.openAccessSettings,
      ),
    );
  }

  Future<void> _tick(CaptureStatus status, String package, {required bool on}) {
    final packages = {...status.packages};
    on ? packages.add(package) : packages.remove(package);
    // The first app ticked turns reading on (when access is given); the
    // last one unticked turns it off.
    final enabled = packages.isEmpty
        ? false
        : status.enabled || (status.accessGranted && status.packages.isEmpty);
    return _save(enabled: enabled, packages: packages);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final status = _status;

    final String? switchHint = status == null
        ? null
        : !status.accessGranted
        ? l10n.inboxNotifSwitchNeedsAccess
        : status.packages.isEmpty
        ? l10n.inboxNotifSwitchNeedsApp
        : null;

    final query = _query.trim().toLowerCase();
    final apps = [
      for (final a in _apps ?? const <LaunchableApp>[])
        if (query.isEmpty || a.label.toLowerCase().contains(query)) a,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxNotifEntry)),
      body: status == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(Insets.lg),
              children: [
                ConstrainedContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.inboxNotifIntro, style: text.bodyMedium),
                      const SizedBox(height: Insets.lg),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.inboxNotifSwitch),
                        subtitle: switchHint == null ? null : Text(switchHint),
                        value: status.enabled,
                        onChanged: switchHint != null && !status.enabled
                            ? null
                            : (on) => _toggle(status, on: on),
                      ),
                      Row(
                        children: [
                          Icon(
                            status.accessGranted ? Icons.check_circle_outline : Icons.error_outline,
                            size: 20,
                            color: status.accessGranted ? colors.income : colors.warning,
                          ),
                          const SizedBox(width: Insets.sm),
                          Expanded(
                            child: Text(
                              status.accessGranted
                                  ? l10n.inboxNotifAccessGranted
                                  : l10n.inboxNotifAccessMissing,
                              style: text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      if (!status.accessGranted) ...[
                        const SizedBox(height: Insets.md),
                        FilledButton(
                          onPressed: _capture.openAccessSettings,
                          child: Text(l10n.inboxNotifGiveAccess),
                        ),
                        const SizedBox(height: Insets.sm),
                        Text(l10n.inboxNotifRestrictedHint, style: text.bodySmall),
                        TextButton(
                          onPressed: _capture.openAppInfo,
                          child: Text(l10n.inboxNotifOpenAppInfo),
                        ),
                      ],
                      const SizedBox(height: Insets.xl),
                      Text(l10n.inboxNotifApps, style: text.titleMedium),
                      const SizedBox(height: Insets.sm),
                      TextField(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          labelText: l10n.inboxNotifSearch,
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: Insets.sm),
                      if (_apps == null)
                        const Padding(
                          padding: EdgeInsets.all(Insets.lg),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (apps.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(Insets.lg),
                          child: Text(l10n.inboxNotifNoMatch, textAlign: TextAlign.center),
                        )
                      else
                        for (final app in apps)
                          CheckboxListTile(
                            key: ValueKey(app.packageName),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.trailing,
                            secondary: _AppIcon(app),
                            title: Text(app.label),
                            value: status.packages.contains(app.packageName),
                            onChanged: (on) => _tick(status, app.packageName, on: on ?? false),
                          ),
                      const SizedBox(height: Insets.lg),
                      OutlinedButton(
                        onPressed: _capture.openAccessSettings,
                        child: Text(l10n.inboxNotifOpenAndroid),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon(this.app);

  final LaunchableApp app;

  @override
  Widget build(BuildContext context) {
    final png = app.iconPng;
    const size = 40.0;
    return SizedBox.square(
      dimension: size,
      child: png == null || png.isEmpty
          ? const Icon(Icons.apps)
          : Image.memory(
              png,
              cacheWidth: 80,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const Icon(Icons.apps),
            ),
    );
  }
}
