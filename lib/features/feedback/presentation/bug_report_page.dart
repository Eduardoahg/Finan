import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/app_version.dart';
import '../../../core/navigation/pop_or_go.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/bug_report.dart';
import '../providers.dart';

/// More > Settings > Report a problem: an anonymous message to the team.
class BugReportPage extends ConsumerStatefulWidget {
  const BugReportPage({super.key});

  @override
  ConsumerState<BugReportPage> createState() => _BugReportPageState();
}

class _BugReportPageState extends ConsumerState<BugReportPage> {
  final _message = TextEditingController();
  BugReportKind _kind = BugReportKind.bug;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final repo = ref.read(bugReportRepositoryProvider);
    if (repo == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await repo.submit(BugReportDraft(kind: _kind, message: _message.text));
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        final messenger = ScaffoldMessenger.of(context);
        final sent = context.l10n.bugReportSent;
        final route = ModalRoute.of(context);
        context.popOrGo(Routes.settings);
        final Future<void> exited = route?.completed ?? Future<void>.value();
        unawaited(exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(sent)))));
      case Err(failure: final ValidationFailure f):
        setState(() => _error = f.fieldErrors[kBugReportMessageField] ?? f.message);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final platform = switch (currentReportPlatform()) {
      ReportPlatform.android => 'Android',
      ReportPlatform.windows => 'Windows',
      ReportPlatform.web => 'Web',
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bugReportTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.md, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<BugReportKind>(
                  segments: [
                    ButtonSegment(value: BugReportKind.bug, label: Text(l10n.bugReportKindBug)),
                    ButtonSegment(value: BugReportKind.idea, label: Text(l10n.bugReportKindIdea)),
                    ButtonSegment(
                      value: BugReportKind.other,
                      label: Text(l10n.bugReportKindOther),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: _sending ? null : (s) => setState(() => _kind = s.first),
                ),
                const SizedBox(height: Insets.lg),
                TextField(
                  key: const Key('bugReportMessage'),
                  controller: _message,
                  enabled: !_sending,
                  minLines: 5,
                  maxLines: 10,
                  maxLength: kBugReportMaxChars,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.bugReportMessageLabel,
                    hintText: l10n.bugReportMessageHint,
                    errorText: _error,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(l10n.bugReportPrivacyNote, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: Insets.sm),
                Text(
                  l10n.bugReportSends(appVersion, platform),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: Insets.lg),
                FilledButton(
                  onPressed: _sending ? null : _send,
                  child: _sending
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.bugReportSend),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
