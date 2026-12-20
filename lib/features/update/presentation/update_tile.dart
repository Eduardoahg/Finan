import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_version.dart';
import '../../../core/result/result.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'update_dialog.dart';

/// Entry of "Más" that looks for a new version on demand.
class UpdateTile extends ConsumerStatefulWidget {
  const UpdateTile({super.key});

  @override
  ConsumerState<UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends ConsumerState<UpdateTile> {
  bool _busy = false;

  Future<void> _search() async {
    setState(() => _busy = true);
    final result = await ref.read(updateRepositoryProvider).check();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok(value: final info?):
        await showUpdateDialog(context, info);
      case Ok():
        _say(context.l10n.updateNone);
      case Err(:final failure):
        _say(failure.message);
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(Icons.system_update_outlined),
      title: Text(l10n.updateSearch),
      subtitle: Text(_busy ? l10n.updateSearching : l10n.updateCurrentVersion(appVersion)),
      enabled: !_busy,
      onTap: _search,
    );
  }
}
