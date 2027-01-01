import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_order.dart';
import '../../accounts/providers.dart';
import '../../transactions/providers.dart';
import '../domain/goal.dart';
import '../domain/goal_pace.dart';
import '../domain/goal_validator.dart';
import '../providers.dart';
import 'goal_labels.dart';

/// Create ([goalId] null) or edit a goal. Loan accounts never appear
/// (`accountsProvider` hides them).
class GoalFormPage extends ConsumerWidget {
  const GoalFormPage({super.key, this.goalId});

  final String? goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value;
    if (accounts == null) return loading;
    final list = [for (final a in accounts) a.account];

    final id = goalId;
    if (id == null) {
      final recent = ref.watch(recentAccountIdsProvider);
      if (!recent.hasValue && !recent.hasError) return loading;
      return _GoalForm(accounts: list, recentAccountIds: recent.value ?? const []);
    }

    final goal = ref.watch(goalProvider(id));
    if (goal.isLoading) return loading;
    final value = goal.value;
    if (value == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(goal.hasError ? l10n.goalFormLoadError : l10n.goalNotFound)),
      );
    }
    // Keyed so the form is built once per goal, not on every stream emission
    // (a rebuild would drop what the user typed).
    return _GoalForm(key: ValueKey(id), accounts: list, goal: value);
  }
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({super.key, required this.accounts, this.recentAccountIds = const [], this.goal});

  /// Every non-loan account, archived ones included.
  final List<Account> accounts;
  final List<String> recentAccountIds;
  final Goal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _notes = TextEditingController();
  String? _accountId;
  late DateTime _startOn;
  DateTime? _deadline;
  String _colorToken = 'slate';
  String? _icon;
  Map<String, String> _errors = const {};
  bool _saving = false;

  bool get _isEdit => widget.goal != null;

  /// Live accounts, plus the goal's own account if it was archived later.
  List<Account> get _choices => [
    for (final a in widget.accounts)
      if (!a.isArchived || a.id == widget.goal?.accountId) a,
  ];

  Account? get _account {
    for (final a in widget.accounts) {
      if (a.id == _accountId) return a;
    }
    return null;
  }

  String get _today => LocalDates.format(ref.read(clockProvider).now());

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    if (g == null) {
      _startOn = LocalDates.parse(_today);
      _accountId = _choices.byRecentUse(widget.recentAccountIds).firstWithMoney?.id;
      return;
    }
    _name.text = g.name;
    _target.text = const MoneyFormatter().toEditableText(
      g.targetMinor,
      Currency.of(g.currencyCode),
    );
    _notes.text = g.notes ?? '';
    _accountId = g.accountId;
    _startOn = LocalDates.parse(g.startOn);
    _deadline = g.deadline == null ? null : LocalDates.parse(g.deadline!);
    _colorToken = g.colorToken;
    _icon = g.icon;
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _applyChristmasTemplate() {
    setState(() {
      _name.text = context.l10n.goalTemplateChristmasName;
      _deadline = LocalDates.parse(GoalTemplates.christmasDeadline(_today));
      _icon = kChristmasGoalIcon;
    });
  }

  /// A deadline one year after the start, as a starting point.
  DateTime get _defaultDeadline => DateTime(_startOn.year + 1, _startOn.month, _startOn.day);

  Future<void> _save() async {
    final l10n = context.l10n;
    final account = _account;
    final errors = <String, String>{};
    if (account == null) errors['account'] = l10n.goalErrorAccount;
    int? target;
    if (account != null) {
      final parsed = MoneyParser.parse(_target.text, account.currency);
      if (!parsed.isOk) {
        errors['target'] = parsed.message!;
      } else if (parsed.value! <= 0) {
        errors['target'] = l10n.goalErrorTarget;
      } else {
        target = parsed.value;
      }
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final deadline = _deadline;
    final result = await ref
        .read(goalRepositoryProvider)
        .save(
          GoalDraft(
            id: widget.goal?.id,
            name: _name.text,
            targetMinor: target!,
            currencyCode: account!.currencyCode,
            accountId: account.id,
            startOn: LocalDates.format(_startOn),
            deadline: deadline == null ? null : LocalDates.format(deadline),
            colorToken: _colorToken,
            icon: _icon,
            notes: _notes.text,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        // While this route leaves, every page kept alive below it would
        // show the snackbar too (duplicate Hero tags): wait for the exit.
        final messenger = ScaffoldMessenger.of(context);
        final route = ModalRoute.of(context);
        context.pop();
        final Future<void> exited = route?.completed ?? Future<void>.value();
        unawaited(
          exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.goalSaved)))),
        );
      case Err(failure: final ValidationFailure f):
        final accountChanged = _isEdit && widget.goal!.accountId != account.id;
        const inline = {'name', 'target', 'account', 'deadline', 'notes'};
        final shown = <String, String>{};
        for (final key in f.fieldErrors.keys) {
          final message = l10n.goalError(key, accountChanged: accountChanged);
          if (inline.contains(key)) {
            shown[key] = message;
          } else if (key == 'currency') {
            shown['account'] = message;
          } else {
            showMessage(context, message);
          }
        }
        setState(() {
          _saving = false;
          _errors = shown;
        });
      case Err(:final failure):
        setState(() => _saving = false);
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = _choices;
    final account = _account;
    final deadline = _deadline;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l10n.goalFormEditTitle : l10n.goalFormNewTitle)),
      body: choices.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(Insets.xl),
                child: Text(l10n.goalFormNoAccounts, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(Insets.lg),
              children: [
                ConstrainedContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEdit) ...[
                        Wrap(
                          spacing: Insets.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(l10n.goalFormTemplateHint),
                            ActionChip(
                              avatar: const Icon(Icons.celebration_outlined, size: 18),
                              label: Text(l10n.goalFormTemplateChristmas),
                              onPressed: _applyChristmasTemplate,
                            ),
                          ],
                        ),
                        formGap,
                      ],
                      TextField(
                        controller: _name,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l10n.goalFormName,
                          errorText: _errors['name'],
                        ),
                      ),
                      formGap,
                      DropdownButtonFormField<String>(
                        key: const ValueKey('goal-form-account'),
                        initialValue: _accountId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.goalFormAccount,
                          errorText: _errors['account'],
                          errorMaxLines: 2,
                        ),
                        items: [
                          for (final a in choices)
                            DropdownMenuItem(
                              value: a.id,
                              child: Text(
                                '${a.name} · ${a.currencyCode}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) => setState(() => _accountId = id),
                      ),
                      formGap,
                      AmountField(
                        controller: _target,
                        currency: account?.currency,
                        label: l10n.goalFormTarget,
                        large: true,
                        errorText: _errors['target'],
                      ),
                      formGap,
                      DateField(
                        value: _startOn,
                        label: l10n.goalFormStart,
                        onChanged: (d) => setState(() => _startOn = d),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.goalFormHasDeadline),
                        value: deadline != null,
                        onChanged: (on) => setState(() => _deadline = on ? _defaultDeadline : null),
                      ),
                      if (deadline != null)
                        DateField(
                          value: deadline,
                          label: l10n.goalFormDeadline,
                          errorText: _errors['deadline'],
                          firstDate: _startOn,
                          onChanged: (d) => setState(() => _deadline = d),
                        ),
                      formGap,
                      Text(l10n.goalFormColor, style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: Insets.sm),
                      ColorTokenPicker(
                        value: _colorToken,
                        onChanged: (t) => setState(() => _colorToken = t),
                      ),
                      formGap,
                      IconField(
                        value: GoalVisuals.catalogKey(_icon),
                        color: context.finanColors.token(_colorToken),
                        original: GoalVisuals.original,
                        onChanged: (icon) => setState(() => _icon = icon),
                      ),
                      formGap,
                      TextField(
                        controller: _notes,
                        maxLines: 3,
                        maxLength: GoalValidator.maxNotesLength,
                        decoration: InputDecoration(
                          labelText: l10n.goalFormNotes,
                          errorText: _errors['notes'],
                        ),
                      ),
                      formGap,
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_isEdit ? l10n.goalFormSave : l10n.goalFormCreate),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
