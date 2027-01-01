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
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_order.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/presentation/own_transfer_hint.dart';
import '../../transactions/providers.dart';
import '../domain/notice_access.dart';
import '../domain/recurring_rule.dart';
import '../domain/schedule.dart';
import '../providers.dart';
import 'notification_permission.dart';
import 'recurring_account_field.dart';
import 'recurring_category_field.dart';
import 'recurring_schedule_fields.dart';

/// Form body shared by create, edit and "Hacer recurrente".
class RecurringRuleForm extends ConsumerStatefulWidget {
  const RecurringRuleForm({
    super.key,
    required this.accounts,
    this.recentAccountIds = const [],
    this.rule,
    this.transaction,
  });

  final List<Account> accounts;

  /// The accounts used last, newest first: a new rule starts on the first.
  final List<String> recentAccountIds;
  final RecurringRule? rule;
  final TransactionEntry? transaction;

  @override
  ConsumerState<RecurringRuleForm> createState() => _RecurringRuleFormState();
}

class _RecurringRuleFormState extends ConsumerState<RecurringRuleForm> {
  static const _formatter = MoneyFormatter();

  late TransactionKind _kind;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  late RecurrenceFrequency _frequency;
  late DateTime _start;
  late DateTime _endDate;
  late RecurringEndKind _endKind;
  late RecurringMode _mode;
  int? _noticeMinute;
  bool _lastDay = false;
  // Not editable here; carried over so editing never drops them.
  String? _incomeSourceId;
  String? _counterpartyId;
  String? _counterpartyName;
  PaymentMethod? _paymentMethod;
  String? _note;
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _toAmount = TextEditingController();
  final _description = TextEditingController();
  final _interval = TextEditingController(text: '1');
  final _monthDay = TextEditingController();
  final _count = TextEditingController();
  Map<String, String> _errors = const {};
  bool _saving = false;

  bool get _isEdit => widget.rule != null;
  bool get _fromTransaction => widget.transaction != null;
  Map<String, Account> get _byId => {for (final a in widget.accounts) a.id: a};
  Account? get _account => _accountId == null ? null : _byId[_accountId];
  Account? get _toAccount => _toAccountId == null ? null : _byId[_toAccountId];
  bool get _needsToAmount =>
      _kind == TransactionKind.transfer &&
      _account != null &&
      _toAccount != null &&
      _account!.currencyCode != _toAccount!.currencyCode;

  @override
  void initState() {
    super.initState();
    final today = ref.read(clockProvider).now();
    _start = DateTime(today.year, today.month, today.day);
    _endDate = DateTime(today.year + 1, today.month, today.day);
    _frequency = RecurrenceFrequency.monthly;
    _endKind = RecurringEndKind.never;
    _mode = RecurringMode.autoPost;
    _kind = TransactionKind.expense;
    _accountId = widget.accounts
        .byRecentUse(widget.recentAccountIds)
        .where((a) => !a.isArchived)
        .firstOrNull
        ?.id;

    final r = widget.rule;
    final t = widget.transaction;
    if (r != null) {
      _load(
        kind: r.kind,
        accountId: r.accountId,
        toAccountId: r.toAccountId,
        amountMinor: r.amountMinor,
        currencyCode: r.currencyCode,
        toAmountMinor: r.toAmountMinor,
      );
      _name.text = r.name;
      _description.text = r.description;
      _categoryId = r.categoryId;
      _incomeSourceId = r.incomeSourceId;
      _counterpartyId = r.counterpartyId;
      _counterpartyName = r.counterpartyName;
      _paymentMethod = r.paymentMethod;
      _note = r.note;
      _mode = r.mode;
      _noticeMinute = r.noticeMinute;
      final s = r.schedule;
      _frequency = s.frequency;
      _interval.text = '${s.interval}';
      _start = LocalDates.parse(s.startOn);
      if (s.byMonthDay == -1) {
        _lastDay = true;
      } else if (s.byMonthDay != null) {
        _monthDay.text = '${s.byMonthDay}';
      }
      if (s.endOn != null) {
        _endKind = RecurringEndKind.onDate;
        _endDate = LocalDates.parse(s.endOn!);
      } else if (s.maxOccurrences != null) {
        _endKind = RecurringEndKind.afterCount;
        _count.text = '${s.maxOccurrences}';
      }
    } else if (t != null) {
      _load(
        kind: t.kind,
        accountId: t.accountId,
        toAccountId: t.toAccountId,
        amountMinor: t.amountMinor,
        currencyCode: t.currencyCode,
        toAmountMinor: t.toAmountMinor,
        toCurrencyCode: t.toCurrencyCode,
      );
      final label = t.description.isNotEmpty ? t.description : (t.counterpartyName ?? '');
      _name.text = label.length > 80 ? label.substring(0, 80) : label;
      _description.text = t.description;
      _categoryId = t.categoryId;
      _incomeSourceId = t.incomeSourceId;
      _counterpartyName = t.counterpartyName;
      _paymentMethod = t.paymentMethod;
      _note = t.note;
      _start = DateTime(t.occurredAt.year, t.occurredAt.month, t.occurredAt.day);
    }
  }

  void _load({
    required TransactionKind kind,
    required String accountId,
    required String? toAccountId,
    required int amountMinor,
    required String currencyCode,
    required int? toAmountMinor,
    String? toCurrencyCode,
  }) {
    _kind = kind;
    _accountId = accountId;
    _toAccountId = toAccountId;
    _amount.text = _formatter.toEditableText(amountMinor, Currency.of(currencyCode));
    final toCurrency = toCurrencyCode ?? _toAccount?.currencyCode;
    if (toAmountMinor != null && toCurrency != null) {
      _toAmount.text = _formatter.toEditableText(toAmountMinor, Currency.of(toCurrency));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _amount, _toAmount, _description, _interval, _monthDay, _count]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setKind(TransactionKind kind) => setState(() {
    _kind = kind;
    _categoryId = null;
    _errors = const {};
    if (kind != TransactionKind.transfer) _toAccountId = null;
    if (kind != TransactionKind.income) _incomeSourceId = null;
    if (kind != TransactionKind.expense) _paymentMethod = null;
  });

  /// Builds the draft from the inputs, or records per-field errors.
  RecurringRuleDraft? _buildDraft() {
    final l10n = context.l10n;
    final account = _account;
    if (account == null) {
      setState(() => _errors = {'account': l10n.recurringSelectAccount});
      return null;
    }
    final errors = <String, String>{};
    final amount = MoneyParser.parse(_amount.text, account.currency);
    if (!amount.isOk) errors['amount'] = amount.message!;
    int? toAmount;
    if (_needsToAmount && _toAmount.text.trim().isNotEmpty) {
      final parsed = MoneyParser.parse(_toAmount.text, _toAccount!.currency);
      parsed.isOk ? toAmount = parsed.value : errors['toAmount'] = parsed.message!;
    }
    final interval = int.tryParse(_interval.text.trim());
    if (interval == null) errors['interval'] = l10n.recurringInvalidNumber;

    int? day;
    final hasDay =
        _frequency == RecurrenceFrequency.monthly || _frequency == RecurrenceFrequency.yearly;
    if (hasDay) {
      if (_lastDay) {
        day = -1;
      } else if (_monthDay.text.trim().isNotEmpty) {
        day = int.tryParse(_monthDay.text.trim());
        if (day == null) errors['byMonthDay'] = l10n.recurringInvalidNumber;
      }
    }
    int? max;
    if (_endKind == RecurringEndKind.afterCount) {
      max = int.tryParse(_count.text.trim());
      if (max == null) errors['maxOccurrences'] = l10n.recurringInvalidNumber;
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return null;
    }
    return RecurringRuleDraft(
      id: widget.rule?.id,
      name: _name.text,
      kind: _kind,
      accountId: account.id,
      toAccountId: _kind == TransactionKind.transfer ? _toAccountId : null,
      amountMinor: amount.value!,
      toAmountMinor: _kind == TransactionKind.transfer ? toAmount : null,
      categoryId: _categoryId,
      incomeSourceId: _incomeSourceId,
      counterpartyId: _counterpartyId,
      counterpartyName: _counterpartyName,
      paymentMethod: _paymentMethod,
      description: _description.text,
      note: _note,
      schedule: RecurringSchedule(
        frequency: _frequency,
        interval: interval!,
        byMonthDay: day,
        startOn: LocalDates.format(_start),
        endOn: _endKind == RecurringEndKind.onDate ? LocalDates.format(_endDate) : null,
        maxOccurrences: max,
      ),
      mode: _mode,
      noticeMinute: _noticeMinute,
    );
  }

  /// Occurrences that saving would post right away (back-dated autoPost).
  int _backdatedCount(RecurringRuleDraft d) {
    final today = LocalDates.format(ref.read(clockProvider).now());
    final s = d.schedule;
    if (d.mode != RecurringMode.autoPost || s.startOn.compareTo(today) >= 0) return 0;
    // The source transaction already is occurrence 1; an edit only
    // re-posts what is still due; an ended rule has no known backlog.
    final String? from = _fromTransaction
        ? Schedule.firstAfter(s, s.startOn)
        : (_isEdit ? widget.rule!.nextDueOn : null);
    if (from == null && (_fromTransaction || _isEdit)) return 0;
    return Schedule.between(s, from: s.startOn, to: today, startingAt: from).length;
  }

  Future<void> _save() async {
    final draft = _buildDraft();
    if (draft == null) return;
    final l10n = context.l10n;
    final count = _backdatedCount(draft);
    if (count > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.recurringBackdatedTitle),
          content: Text(l10n.recurringBackdatedBody(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.recurringCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.recurringBackdatedConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final repo = ref.read(recurringRepositoryProvider);
    final tx = widget.transaction;
    final result = tx == null
        ? await repo.save(draft)
        : await repo.createFromTransaction(tx.id, draft);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        ref.invalidate(transactionByIdProvider);
        unawaited(requestNotificationPermissionOnce(ref));
        // While this route leaves, every page kept alive below it would
        // show the snackbar too (duplicate Hero tags): wait for the exit.
        final messenger = ScaffoldMessenger.of(context);
        final route = ModalRoute.of(context);
        context.pop();
        final Future<void> exited = route?.completed ?? Future<void>.value();
        unawaited(
          exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.recurringSaved)))),
        );
      case Err(:final failure):
        setState(() => _errors = handleFailure(context, failure));
    }
  }

  /// Accounts offered in a dropdown: active ones plus the ones already picked.
  List<Account> _options({required String? exclude}) => [
    for (final a in widget.accounts)
      if ((!a.isArchived || a.id == _accountId || a.id == _toAccountId) && a.id != exclude) a,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final accent = switch (_kind) {
      TransactionKind.income => colors.income,
      TransactionKind.transfer => colors.transfer,
      _ => colors.expense,
    };
    final isTransfer = _kind == TransactionKind.transfer;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l10n.recurringEdit : l10n.recurringNew)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<TransactionKind>(
                  segments: [
                    ButtonSegment(
                      value: TransactionKind.expense,
                      label: Text(l10n.recurringKindExpense),
                    ),
                    ButtonSegment(
                      value: TransactionKind.income,
                      label: Text(l10n.recurringKindIncome),
                    ),
                    ButtonSegment(
                      value: TransactionKind.transfer,
                      label: Text(l10n.txKindOwnAccounts),
                    ),
                  ],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => _setKind(s.first),
                ),
                if (isTransfer && !_isEdit) ...[
                  const SizedBox(height: Insets.md),
                  OwnTransferHint(
                    onUseExpense: () {
                      _setKind(TransactionKind.expense);
                      setState(() => _paymentMethod = PaymentMethod.bankTransfer);
                    },
                  ),
                ],
                const SizedBox(height: Insets.xl),
                TextField(
                  controller: _name,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.recurringFieldName,
                    hintText: l10n.recurringFieldNameHint,
                    errorText: _errors['name'],
                    counterText: '',
                  ),
                ),
                formGap,
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: accent, width: 3)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: Insets.md),
                    child: AmountField(
                      controller: _amount,
                      currency: _account?.currency,
                      label: isTransfer ? l10n.recurringFieldAmountSent : l10n.recurringFieldAmount,
                      large: true,
                      errorText: _errors['amount'],
                    ),
                  ),
                ),
                formGap,
                RecurringAccountField(
                  label: isTransfer ? l10n.recurringFieldFromAccount : l10n.recurringFieldAccount,
                  accounts: _options(exclude: null),
                  value: _accountId,
                  errorText: _errors['account'],
                  onChanged: (id) => setState(() => _accountId = id),
                ),
                if (isTransfer) ...[
                  formGap,
                  RecurringAccountField(
                    label: l10n.recurringFieldToAccount,
                    accounts: _options(exclude: _accountId),
                    value: _toAccountId,
                    errorText: _errors['toAccount'],
                    onChanged: (id) => setState(() => _toAccountId = id),
                  ),
                  if (_needsToAmount) ...[
                    formGap,
                    AmountField(
                      controller: _toAmount,
                      currency: _toAccount?.currency,
                      label: l10n.recurringFieldAmountReceived,
                      errorText: _errors['toAmount'],
                    ),
                  ],
                  const SizedBox(height: Insets.sm),
                  Text(l10n.recurringTransferNote, style: Theme.of(context).textTheme.bodySmall),
                ] else ...[
                  formGap,
                  RecurringCategoryField(
                    kind: _kind == TransactionKind.income
                        ? CategoryKind.income
                        : CategoryKind.expense,
                    value: _categoryId,
                    errorText: _errors['category'],
                    onChanged: (id) => setState(() => _categoryId = id),
                  ),
                ],
                formGap,
                TextField(
                  controller: _description,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.recurringFieldDescription,
                    helperText:
                        _kind == TransactionKind.expense &&
                            _paymentMethod == PaymentMethod.bankTransfer
                        ? l10n.txPaidToHelper
                        : null,
                    helperMaxLines: 2,
                    errorText: _errors['description'],
                    counterText: '',
                  ),
                ),
                const SizedBox(height: Insets.xl),
                RecurringScheduleFields(
                  frequency: _frequency,
                  onFrequency: (f) => setState(() => _frequency = f),
                  interval: _interval,
                  monthDay: _monthDay,
                  lastDay: _lastDay,
                  onLastDay: (v) => setState(() => _lastDay = v),
                  start: _start,
                  onStart: (d) => setState(() => _start = d),
                  startLocked: _fromTransaction,
                  noticeMinute: _noticeMinute,
                  onNoticeMinute: (m) => setState(() => _noticeMinute = m),
                  noticesLate: ref.watch(noticeAccessProvider).value == NoticeAccess.late,
                  endKind: _endKind,
                  onEndKind: (k) => setState(() => _endKind = k),
                  endDate: _endDate,
                  onEndDate: (d) => setState(() => _endDate = d),
                  count: _count,
                  mode: _mode,
                  onMode: (m) => setState(() => _mode = m),
                  errors: _errors,
                ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_isEdit ? l10n.recurringSaveChanges : l10n.recurringSave),
                ),
                const SizedBox(height: Insets.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
