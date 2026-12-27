import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'pin_check.dart';

/// Asks for the PIN, if there is one, before something that an open app must
/// not be enough for. False when the user goes back.
Future<bool> confirmCurrentPin(BuildContext context, WidgetRef ref) async {
  // Without a readable record there is no PIN to ask for; getting past the
  // lock took confirming the account.
  if (ref.read(appLockProvider).record == null) return true;
  return await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => const ConfirmPinPage())) ??
      false;
}

/// Asks for the current PIN before a change. Pops `true` when it is right.
class ConfirmPinPage extends ConsumerWidget {
  const ConfirmPinPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.currentPinTitle)),
    body: ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        ConstrainedContent(
          child: PinCheck(
            check: ref.read(appLockProvider.notifier).confirmPin,
            onAccepted: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    ),
  );
}
