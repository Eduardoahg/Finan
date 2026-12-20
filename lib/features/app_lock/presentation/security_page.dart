import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/privacy/device_privacy.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/providers.dart';
import '../domain/auto_lock_policy.dart';
import '../domain/lock_record.dart';
import '../providers.dart';
import 'biometric_prompt.dart';
import 'confirm_pin_page.dart';
import 'lock_platform.dart';
import 'set_pin_page.dart';

/// More > Security: the lock of this device and its options.
class SecurityPage extends ConsumerWidget {
  const SecurityPage({super.key});

  Future<bool> _confirm(BuildContext context, WidgetRef ref) async {
    // Without a readable record there is no PIN to ask for; getting here
    // took confirming the account.
    if (ref.read(appLockProvider).unreadable) return true;
    return await Navigator.of(context)
            .push<bool>(MaterialPageRoute(builder: (_) => const ConfirmPinPage())) ??
        false;
  }

  void _choosePin(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SetPinPage()));

  void _report(BuildContext context, Result<void> result) {
    if (result case Err<void>(:final failure) when context.mounted) {
      showMessage(context, failure.message);
    }
  }

  Future<void> _toggleLock(BuildContext context, WidgetRef ref, {required bool on}) async {
    if (on) return _choosePin(context);
    final lock = ref.read(appLockProvider.notifier);
    if (!await _confirm(context, ref)) return;
    final result = await lock.turnOff();
    if (context.mounted) _report(context, result);
  }

  Future<void> _changePin(BuildContext context, WidgetRef ref) async {
    if (await _confirm(context, ref) && context.mounted) _choosePin(context);
  }

  Future<void> _toggleBiometrics(BuildContext context, WidgetRef ref, {required bool on}) async {
    final lock = ref.read(appLockProvider.notifier);
    if (on) {
      if (!await _confirm(context, ref) || !context.mounted) return;
      // One good try first, so it is known to work here.
      if (!await askBiometrics(context, ref)) return;
    }
    final result = await lock.update((r) => r.copyWith(biometrics: on));
    if (context.mounted) _report(context, result);
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    LockRecord Function(LockRecord record) change,
  ) async {
    final result = await ref.read(appLockProvider.notifier).update(change);
    if (context.mounted) _report(context, result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lock = ref.watch(appLockProvider);
    final record = lock.record;
    final canUseBiometrics = ref.watch(biometricsAvailableProvider).value ?? false;
    final tiles = [
      SwitchListTile(
        key: const ValueKey('security-pin'),
        secondary: const Icon(Icons.lock_outline),
        title: Text(l10n.securityPinSwitch),
        subtitle: Text(l10n.securityPinSwitchHelp),
        value: lock.enabled,
        onChanged: (on) => _toggleLock(context, ref, on: on),
      ),
      if (lock.enabled)
        ListTile(
          leading: const Icon(Icons.pin_outlined),
          title: Text(l10n.securityChangePin),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _changePin(context, ref),
        ),
      if (record != null) ...[
        if (canUseBiometrics || record.biometrics)
          SwitchListTile(
            key: const ValueKey('security-biometrics'),
            secondary: const Icon(Icons.fingerprint),
            title: Text(l10n.securityBiometrics),
            subtitle: Text(l10n.securityBiometricsHelp),
            value: record.biometrics,
            onChanged: (on) => _toggleBiometrics(context, ref, on: on),
          ),
        PopupMenuButton<AutoLockDelay>(
          tooltip: l10n.securityDelay,
          initialValue: record.delay,
          onSelected: (delay) => _update(context, ref, (r) => r.copyWith(delay: delay)),
          itemBuilder: (_) => [
            for (final delay in AutoLockDelay.values)
              PopupMenuItem(value: delay, child: Text(_delayText(l10n, delay))),
          ],
          child: ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text(l10n.securityDelay),
            subtitle: Text(_delayText(l10n, record.delay)),
            trailing: const Icon(Icons.expand_more),
          ),
        ),
        if (isWindowedPlatform)
          SwitchListTile(
            secondary: const Icon(Icons.web_asset_off_outlined),
            title: Text(l10n.securityHideOnBlur),
            subtitle: Text(l10n.securityHideOnBlurHelp),
            value: record.hideOnBlur,
            onChanged: (on) => _update(context, ref, (r) => r.copyWith(hideOnBlur: on)),
          ),
      ],
      if (ref.watch(canBlockScreenshotsProvider).value ?? false)
        SwitchListTile(
          key: const ValueKey('security-screenshots'),
          secondary: const Icon(Icons.screenshot_outlined),
          title: Text(l10n.securityBlockScreenshots),
          value: ref.watch(blockScreenshotsProvider),
          onChanged: (on) async {
            final done = await ref.read(blockScreenshotsProvider.notifier).set(on: on);
            if (!done && context.mounted) showMessage(context, l10n.securityNotChanged);
          },
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, tile) in tiles.indexed) ...[
                        if (i > 0) const Divider(indent: 56),
                        tile,
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Text(l10n.securityLimits, style: Theme.of(context).textTheme.bodySmall),
                if (!ref.watch(cloudEnabledProvider)) ...[
                  const SizedBox(height: Insets.sm),
                  Text(l10n.securityNoRecovery, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _delayText(AppLocalizations l10n, AutoLockDelay delay) =>
      delay == AutoLockDelay.immediately
      ? l10n.securityDelayNow
      : l10n.securityDelayMinutes(delay.duration.inMinutes);
}
