import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/navigation/pop_or_go.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/inbox_repository.dart';
import '../domain/readers/alert_reader.dart';
import '../providers.dart';

/// Paste the text of a bank alert; it is read on the device and lands in
/// the review inbox. The text itself is never stored.
class PasteAlertPage extends ConsumerStatefulWidget {
  const PasteAlertPage({super.key});

  @override
  ConsumerState<PasteAlertPage> createState() => _PasteAlertPageState();
}

class _PasteAlertPageState extends ConsumerState<PasteAlertPage> {
  final _text = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    setState(() => _busy = true);
    final r = await ref.read(inboxRepositoryProvider).addFromPaste(_text.text);
    if (!mounted) return;
    setState(() => _busy = false);
    final l10n = context.l10n;
    switch (r) {
      case Ok(value: Added()):
        context.popOrGo(Routes.inbox);
      case Ok(value: AlreadyPasted()):
        showMessage(context, l10n.inboxAlreadyPasted);
      case Ok(value: NoAmount()):
        showMessage(context, l10n.inboxNoAmount);
      case Err():
        showMessage(context, l10n.inboxError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxPaste)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _text,
                  minLines: 6,
                  maxLines: 14,
                  maxLength: AlertReaders.maxInputChars,
                  decoration: InputDecoration(
                    hintText: l10n.inboxPasteHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: Insets.md),
                FilledButton(onPressed: _busy ? null : _read, child: Text(l10n.inboxRead)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
