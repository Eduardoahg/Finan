import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'pin_check.dart';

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
