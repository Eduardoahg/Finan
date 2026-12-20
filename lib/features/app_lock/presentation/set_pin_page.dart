import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'new_pin_entry.dart';

/// Chooses the first PIN or another one.
class SetPinPage extends ConsumerStatefulWidget {
  const SetPinPage({super.key});

  @override
  ConsumerState<SetPinPage> createState() => _SetPinPageState();
}

class _SetPinPageState extends ConsumerState<SetPinPage> {
  bool _busy = false;
  String? _error;

  Future<void> _save(String pin) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(appLockProvider.notifier).setPin(pin);
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        Navigator.of(context).pop();
      case Err<void>(:final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.securityTitle)),
    body: ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        ConstrainedContent(
          child: NewPinEntry(busy: _busy, error: _error, onChosen: _save),
        ),
      ],
    ),
  );
}
