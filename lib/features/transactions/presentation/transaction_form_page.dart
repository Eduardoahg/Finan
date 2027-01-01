import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_order.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_picker.dart';
import '../../counterparties/domain/counterparty.dart';
import '../../counterparties/providers.dart';
import '../../inbox/providers.dart';
import '../../income_sources/domain/income_source.dart';
import '../../income_sources/providers.dart';
import '../../loans/presentation/guarantee_shortfall.dart';
import '../../receipts/domain/receipt_data.dart';
import '../../receipts/presentation/receipt_scan_section.dart';
import '../../savings/domain/withdrawal_lock.dart';
import '../../savings/presentation/withdrawal_lock.dart';
import '../../savings/providers.dart';
import '../../settings/providers.dart';
import '../domain/transaction_entry.dart';
import '../domain/transaction_validator.dart';
import '../providers.dart';
import 'linked_transaction_view.dart';
import 'own_transfer_hint.dart';

/// Create or edit an income, expense or transfer.
class TransactionFormPage extends ConsumerWidget {
  const TransactionFormPage({
    super.key,
    this.transactionId,
    this.initialKind,
    this.initialAccountId,
    this.initialToAccountId,
    this.prefill,
    this.onSubmitDraft,
    this.header,
  });

  final String? transactionId;
  final TransactionKind? initialKind;
  final String? initialAccountId;

  /// Destination of a new transfer (e.g. "Pagar tarjeta").
  final String? initialToAccountId;

  /// Prefills a new movement from a draft (e.g. a pending occurrence).
  final TransactionDraft? prefill;

  /// Replaces the default save: the form hands the validated draft to the
  /// caller and, on success, pops with that draft.
  final Future<Result<Object?>> Function(TransactionDraft draft)? onSubmitDraft;

  /// Shown above the fields of a new movement (e.g. the text being typed in).
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final settings = ref.watch(appSettingsProvider).value;
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value;
    final recent = ref.watch(recentAccountIdsProvider);
    if (settings == null || accounts == null || !(recent.hasValue || recent.hasError)) {
      return loading;
    }
    final list = [for (final a in accounts) a.account];
    final recentIds = recent.value ?? const <String>[];

    final id = transactionId;
    if (id == null) {
      return _TransactionForm(
        initial: null,
        initialKind: prefill?.kind ?? initialKind ?? TransactionKind.expense,
        // A prefill without an account ('') leaves the form's last-used
        // default, or an empty origin in a transfer.
        initialAccountId: (prefill?.accountId.isNotEmpty ?? false)
            ? prefill!.accountId
            : initialAccountId,
        initialToAccountId: initialToAccountId,
        prefill: prefill,
        onSubmitDraft: onSubmitDraft,
        header: header,
        baseCurrency: settings.baseCurrency,
        accounts: list,
        recentAccountIds: recentIds,
      );
    }
    return ref
        .watch(transactionByIdProvider(id))
        .when(
          loading: () => loading,
          error: (_, _) => Scaffold(body: Center(child: Text(context.l10n.transactionLoadError))),
          data: (entry) => entry == null
              ? Scaffold(body: Center(child: Text(context.l10n.recurringTransactionNotFound)))
              : entry.loanId != null || entry.goalId != null
              ? LinkedTransactionView(
                  entry: entry,
                  accounts: {
                    for (final a
                        in ref
                                .watch(
                                  accountsProvider(
                                    includeArchived: true,
                                    includeLoanAccounts: true,
                                  ),
                                )
                                .value ??
                            const <AccountWithBalance>[])
                      a.account.id: a.account,
                  },
                )
              : _TransactionForm(
                  initial: entry,
                  initialKind: entry.kind,
                  initialAccountId: entry.accountId,
                  baseCurrency: settings.baseCurrency,
                  accounts: list,
                  recentAccountIds: recentIds,
                ),
        );
  }
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({
    required this.initial,
    required this.initialKind,
    required this.initialAccountId,
    required this.baseCurrency,
    required this.accounts,
    required this.recentAccountIds,
    this.initialToAccountId,
    this.prefill,
    this.onSubmitDraft,
    this.header,
  });

  final String? initialToAccountId;
  final Widget? header;

  final TransactionDraft? prefill;
  final Future<Result<Object?>> Function(TransactionDraft draft)? onSubmitDraft;
  final TransactionEntry? initial;
  final TransactionKind initialKind;
  final String? initialAccountId;
  final String baseCurrency;
  final List<Account> accounts;
  final List<String> recentAccountIds;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  static const _formatter = MoneyFormatter();

  late TransactionKind _kind;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String? _incomeSourceId;
  PaymentMethod? _paymentMethod;
  late DateTime _date;
  late TransactionStatus _status;
  final _amount = TextEditingController();
  final _toAmount = TextEditingController();
  final _rate = TextEditingController();
  final _counterparty = TextEditingController();
  final _description = TextEditingController();
  final _note = TextEditingController();
  final _tags = TextEditingController();
  final _counterpartyFocus = FocusNode();
  Map<String, String> _errors = const {};
  bool _saving = false;
  bool _scanning = false;
  bool _dateChanged = false;

  bool get _isEdit => widget.initial != null;
  bool get _isAdjustment => _kind == TransactionKind.adjustment;

  Map<String, Account> get _byId => {for (final a in widget.accounts) a.id: a};

  List<Account> get _selectableAccounts => [
    for (final a in widget.accounts)
      if (!a.isArchived || a.id == _accountId || a.id == _toAccountId) a,
  ];

  Account? get _account => _accountId == null ? null : _byId[_accountId];
  Account? get _toAccount => _toAccountId == null ? null : _byId[_toAccountId];

  bool get _needsRate => _account != null && _account!.currencyCode != widget.baseCurrency;
  bool get _needsToAmount =>
      _kind == TransactionKind.transfer &&
      _account != null &&
      _toAccount != null &&
      _account!.currencyCode != _toAccount!.currencyCode;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _kind = widget.initialKind;
    _status = e?.status ?? TransactionStatus.cleared;
    _date = e?.occurredAt ?? DateTime.now();
    final active = [
      for (final a in widget.accounts.byRecentUse(widget.recentAccountIds))
        if (!a.isArchived) a,
    ];
    _accountId = widget.initialAccountId ?? active.firstOrNull?.id;
    final to = widget.initialToAccountId;
    if (e == null && to != null && _byId.containsKey(to)) {
      _toAccountId = to;
      // A transfer never goes from an account to itself.
      if (widget.initialAccountId == null || _accountId == to) {
        _accountId = [
          for (final a in active)
            if (a.id != to) a,
        ].firstWithMoney?.id;
      }
    }
    if (e != null) {
      final currency = Currency.of(e.currencyCode);
      _amount.text = _formatter.toEditableText(e.amountMinor, currency);
      _toAccountId = e.toAccountId;
      if (e.toAmountMinor != null && e.toCurrencyCode != null) {
        _toAmount.text = _formatter.toEditableText(
          e.toAmountMinor!,
          Currency.of(e.toCurrencyCode!),
        );
      }
      if (e.currencyCode != widget.baseCurrency) _rate.text = FxConverter.formatRate(e.fxRateE8);
      _categoryId = e.categoryId;
      _incomeSourceId = e.incomeSourceId;
      _paymentMethod = e.paymentMethod;
      _counterparty.text = e.counterpartyName ?? '';
      _description.text = e.description;
      _note.text = e.note ?? '';
      _tags.text = e.tags.join(', ');
    } else {
      final p = widget.prefill;
      if (p != null) _applyPrefill(p);
      _prefillRate();
    }
  }

  void _applyPrefill(TransactionDraft p) {
    _date = p.occurredAt;
    _status = p.status;
    _toAccountId = p.toAccountId;
    // A transfer with no known origin: the person picks it.
    if (p.kind == TransactionKind.transfer && p.accountId.isEmpty) _accountId = null;
    _categoryId = p.categoryId;
    _incomeSourceId = p.incomeSourceId;
    _paymentMethod = p.paymentMethod;
    _counterparty.text = p.counterpartyName ?? '';
    _description.text = p.description;
    _note.text = p.note ?? '';
    _tags.text = p.tags.join(', ');
    final account = _byId[p.accountId] ?? _byId[p.toAccountId];
    if (account != null) {
      _amount.text = _formatter.toEditableText(p.amountMinor, account.currency);
    }
    final toAccount = _byId[p.toAccountId];
    if (p.toAmountMinor != null && toAccount != null) {
      _toAmount.text = _formatter.toEditableText(p.toAmountMinor!, toAccount.currency);
    }
  }

  @override
  void dispose() {
    for (final c in [_amount, _toAmount, _rate, _counterparty, _description, _note, _tags]) {
      c.dispose();
    }
    _counterpartyFocus.dispose();
    super.dispose();
  }

  /// Suggests the last rate used for the account currency.
  Future<void> _prefillRate() async {
    final account = _account;
    if (account == null || account.currencyCode == widget.baseCurrency) return;
    final rate = await ref
        .read(transactionRepositoryProvider)
        .latestRate(account.currencyCode, widget.baseCurrency);
    if (!mounted || rate == null || _rate.text.isNotEmpty) return;
    setState(() => _rate.text = FxConverter.formatRate(rate));
  }

  /// Only for an expense written from scratch: other forms already know their
  /// data.
  bool get _canScan =>
      !_isEdit &&
      widget.prefill == null &&
      widget.onSubmitDraft == null &&
      _kind == TransactionKind.expense &&
      ref.watch(imageTextReaderProvider).supported;

  /// Fills what the receipt says, asking first when it would change something
  /// already filled in. Returns whether it was applied.
  Future<bool> _applyReceipt(ReceiptData receipt) async {
    final amountMinor = receipt.amountMinor;
    final account = _account;
    final amount = amountMinor == null || account == null
        ? null
        : _formatter.toEditableText(amountMinor, account.currency);
    final merchant = receipt.merchant;
    final occurredOn = receipt.occurredOn;
    bool changes(TextEditingController field, String? value) =>
        value != null && field.text.trim().isNotEmpty && field.text.trim() != value;
    final replaces =
        changes(_amount, amount) ||
        changes(_counterparty, merchant) ||
        (_dateChanged && occurredOn != null && occurredOn != LocalDates.format(_date));
    if (replaces && !await confirmReceiptReplace(context)) return false;
    if (!mounted || _kind != TransactionKind.expense) return false;
    setState(() {
      if (amount != null) _amount.text = amount;
      if (merchant != null) _counterparty.text = merchant;
      if (occurredOn != null) _date = LocalDates.parse(occurredOn);
      _errors = const {};
    });
    return true;
  }

  void _setKind(TransactionKind kind) {
    setState(() {
      _kind = kind;
      // The scan section goes away and drops what it was reading.
      _scanning = false;
      _categoryId = null;
      _errors = const {};
      if (kind != TransactionKind.transfer) _toAccountId = null;
      if (kind != TransactionKind.income) _incomeSourceId = null;
      if (kind != TransactionKind.expense) _paymentMethod = null;
    });
  }

  void _applySource(IncomeSource? source) {
    setState(() {
      _incomeSourceId = source?.id;
      if (source == null) return;
      final defaultAccount = source.defaultAccountId;
      if (defaultAccount != null && _byId[defaultAccount]?.isArchived == false) {
        _accountId = defaultAccount;
      }
      _categoryId = source.defaultCategoryId ?? _categoryId;
      if (_counterparty.text.trim().isEmpty && source.defaultPayerName != null) {
        _counterparty.text = source.defaultPayerName!;
      }
    });
    _prefillRate();
  }

  Future<void> _save() async {
    final account = _account;
    final errors = <String, String>{};
    if (account == null) {
      setState(() => _errors = {'account': context.l10n.recurringSelectAccount});
      return;
    }
    final amount = MoneyParser.parse(_amount.text, account.currency, allowNegative: _isAdjustment);
    if (!amount.isOk) errors['amount'] = amount.message!;

    int? toAmount;
    if (_needsToAmount) {
      final parsed = MoneyParser.parse(_toAmount.text, _toAccount!.currency);
      parsed.isOk ? toAmount = parsed.value : errors['toAmount'] = parsed.message!;
    }
    int? rate;
    if (_needsRate) {
      final parsed = FxConverter.parseRate(_rate.text);
      parsed.isOk ? rate = parsed.value : errors['fxRate'] = context.l10n.commonInvalidRate;
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    if (!await _confirmIfLocked(account, amount.value!)) return;
    if (!mounted) return;

    final draft = TransactionDraft(
      id: widget.initial?.id,
      kind: _kind,
      accountId: account.id,
      amountMinor: amount.value!,
      occurredAt: _combineDate(_date, widget.initial?.occurredAt),
      status: _status,
      toAccountId: _kind == TransactionKind.transfer ? _toAccountId : null,
      toAmountMinor: toAmount,
      fxRateE8: rate,
      categoryId: _categoryId,
      incomeSourceId: _incomeSourceId,
      counterpartyName: _counterparty.text,
      paymentMethod: _paymentMethod,
      description: _description.text,
      note: _note.text,
      tags: TransactionValidator.parseTags(_tags.text),
      origin: widget.initial?.origin ?? TransactionOrigin.manual,
    );

    setState(() => _saving = true);
    final submit = widget.onSubmitDraft;
    final Result<Object?> result = submit != null
        ? await submit(draft)
        : await ref.read(transactionRepositoryProvider).save(draft);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        ref.invalidate(transactionByIdProvider);
        context.pop(submit == null ? null : draft);
        showMessage(
          context,
          _isEdit ? context.l10n.transactionUpdated : context.l10n.transactionSaved,
        );
      case Err(:final failure):
        setState(() => _errors = handleFailure(context, failure));
    }
  }

  /// Money leaving a locked savings account (contributions, programmed or
  /// certificate before its date) or dipping below what loans pledge on it
  /// needs a confirmation, in one dialog. It warns, it does not block. Edits
  /// that keep the account, kind and date are not asked about the lock again
  /// (moving the date into the locked period is), and an edit that takes out
  /// no more than before is not asked about the guarantee again.
  Future<bool> _confirmIfLocked(Account account, int amountMinor) async {
    final outgoing = _kind == TransactionKind.expense || _kind == TransactionKind.transfer;
    if (!outgoing) return true;
    final date = LocalDates.format(_date);
    final initial = widget.initial;
    final unchanged =
        initial != null &&
        initial.accountId == account.id &&
        initial.kind == _kind &&
        LocalDates.format(initial.occurredAt) == date;
    SavingsLockReason? reason;
    if (!unchanged) {
      final profile = ref
          .read(savingsProfilesProvider)
          .value
          ?.where((p) => p.accountId == account.id)
          .firstOrNull;
      reason = WithdrawalLock.reason(profile, date);
    }
    int? shortfall;
    if (account.type == AccountType.savings) {
      final alreadyOut =
          initial != null &&
              initial.accountId == account.id &&
              (initial.kind == TransactionKind.expense || initial.kind == TransactionKind.transfer)
          ? initial.amountMinor
          : 0;
      if (amountMinor > alreadyOut) {
        shortfall = await guaranteeShortfall(
          ref,
          accountId: account.id,
          withdrawMinor: amountMinor,
          returnedMinor: alreadyOut,
        );
        if (!mounted) return false;
      }
    }
    if (reason == null && shortfall == null) return true;
    return confirmLockedWithdrawal(
      context,
      lock: reason,
      guaranteeShortfallMinor: shortfall,
      currencyCode: account.currencyCode,
    );
  }

  /// Keeps the original time of day when editing, or uses "now" for today.
  static DateTime _combineDate(DateTime date, DateTime? original) {
    final time = original ?? DateTime.now();
    return DateTime(date.year, date.month, date.day, time.hour, time.minute, time.second);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.transactionDeleteTitle),
        content: Text(context.l10n.transactionDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = ref.read(transactionRepositoryProvider);
    final id = widget.initial!.id;
    final result = await repo.delete(id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        context.pop();
        showMessage(
          context,
          context.l10n.transactionDeleted,
          action: SnackBarAction(label: context.l10n.commonUndo, onPressed: () => repo.restore(id)),
        );
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Kept alive for the locked-withdrawal check on save.
    ref.watch(savingsProfilesProvider);
    final colors = context.finanColors;
    final accent = switch (_kind) {
      TransactionKind.income => colors.income,
      TransactionKind.expense => colors.expense,
      TransactionKind.transfer => colors.transfer,
      TransactionKind.adjustment => colors.textSecondary,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? context.l10n.transactionEditTitle : context.l10n.actionNewTransaction,
        ),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: context.l10n.commonDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.header != null) ...[widget.header!, const SizedBox(height: Insets.lg)],
                if (!_isAdjustment)
                  SegmentedButton<TransactionKind>(
                    segments: [
                      ButtonSegment(
                        value: TransactionKind.expense,
                        label: Text(context.l10n.recurringKindExpense),
                      ),
                      ButtonSegment(
                        value: TransactionKind.income,
                        label: Text(context.l10n.recurringKindIncome),
                      ),
                      ButtonSegment(
                        value: TransactionKind.transfer,
                        label: Text(context.l10n.txKindOwnAccounts),
                      ),
                    ],
                    selected: {_kind},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => _setKind(s.first),
                  )
                else
                  Text(
                    context.l10n.transactionBalanceAdjustment,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                if (_kind == TransactionKind.transfer && !_isEdit) ...[
                  const SizedBox(height: Insets.md),
                  OwnTransferHint(
                    onUseExpense: () {
                      _setKind(TransactionKind.expense);
                      setState(() => _paymentMethod = PaymentMethod.bankTransfer);
                    },
                  ),
                ],
                if (_canScan) ...[
                  const SizedBox(height: Insets.md),
                  ReceiptScanSection(
                    accountCurrency: _account?.currency ?? Currency.of(widget.baseCurrency),
                    baseCurrency: widget.baseCurrency,
                    onBusyChanged: (busy) => setState(() => _scanning = busy),
                    onFound: _applyReceipt,
                  ),
                ],
                const SizedBox(height: Insets.xl),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: accent, width: 3)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: Insets.md),
                    child: AmountField(
                      controller: _amount,
                      currency: _account?.currency,
                      label: _kind == TransactionKind.transfer
                          ? context.l10n.recurringFieldAmountSent
                          : context.l10n.commonAmount,
                      allowNegative: _isAdjustment,
                      large: true,
                      autofocus: !_isEdit,
                      errorText: _errors['amount'],
                    ),
                  ),
                ),
                formGap,
                _accountDropdown(
                  label: _kind == TransactionKind.transfer
                      ? context.l10n.recurringFieldFromAccount
                      : context.l10n.commonAccount,
                  value: _accountId,
                  errorKey: 'account',
                  onChanged: (id) {
                    setState(() {
                      _accountId = id;
                      _rate.clear();
                    });
                    _prefillRate();
                  },
                ),
                if (_kind == TransactionKind.transfer) ...[
                  formGap,
                  _accountDropdown(
                    label: context.l10n.recurringFieldToAccount,
                    value: _toAccountId,
                    errorKey: 'toAccount',
                    exclude: _accountId,
                    onChanged: (id) => setState(() => _toAccountId = id),
                  ),
                  if (_needsToAmount) ...[
                    formGap,
                    AmountField(
                      controller: _toAmount,
                      currency: _toAccount?.currency,
                      label: context.l10n.recurringFieldAmountReceived,
                      helperText: context.l10n.transactionReceivedHelp,
                      errorText: _errors['toAmount'],
                    ),
                  ],
                  const SizedBox(height: Insets.sm),
                  Text(
                    context.l10n.recurringTransferNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (_needsRate) ...[
                  formGap,
                  TextField(
                    controller: _rate,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: context.l10n.commonRateFromTo(
                        _account!.currencyCode,
                        widget.baseCurrency,
                      ),
                      helperText: context.l10n.transactionRateHelp(
                        _account!.currencyCode,
                        widget.baseCurrency,
                      ),
                      helperMaxLines: 2,
                      errorText: _errors['fxRate'],
                    ),
                  ),
                ],
                formGap,
                DateField(
                  value: _date,
                  errorText: _errors['date'],
                  onChanged: (d) => setState(() {
                    _date = d;
                    _dateChanged = true;
                  }),
                ),
                if (_kind == TransactionKind.income) ...[formGap, _incomeSourceDropdown()],
                if (_kind == TransactionKind.income || _kind == TransactionKind.expense) ...[
                  formGap,
                  CategoryPickerField(
                    kind: _kind == TransactionKind.income
                        ? CategoryKind.income
                        : CategoryKind.expense,
                    txKind: _kind,
                    value: _categoryId,
                    errorText: _errors['category'],
                    onChanged: (id) => setState(() => _categoryId = id),
                  ),
                  formGap,
                  _counterpartyField(),
                ],
                if (_kind == TransactionKind.expense) ...[
                  formGap,
                  DropdownButtonFormField<PaymentMethod?>(
                    isExpanded: true,
                    initialValue: _paymentMethod,
                    decoration: InputDecoration(labelText: context.l10n.transactionPaymentMethod),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(context.l10n.transactionMethodUnset),
                      ),
                      for (final m in PaymentMethod.values)
                        DropdownMenuItem(value: m, child: Text(m.label)),
                    ],
                    onChanged: (m) => setState(() => _paymentMethod = m),
                  ),
                ],
                formGap,
                TextField(
                  controller: _description,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: context.l10n.recurringFieldDescription,
                    helperText:
                        _kind == TransactionKind.expense &&
                            _paymentMethod == PaymentMethod.bankTransfer
                        ? context.l10n.txPaidToHelper
                        : null,
                    helperMaxLines: 2,
                    errorText: _errors['description'],
                    counterText: '',
                  ),
                ),
                formGap,
                TextField(
                  controller: _tags,
                  decoration: InputDecoration(
                    labelText: context.l10n.transactionTagsOptional,
                    hintText: context.l10n.transactionTagsHint,
                    errorText: _errors['tags'],
                  ),
                ),
                formGap,
                TextField(
                  controller: _note,
                  maxLength: 1000,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: context.l10n.transactionNoteOptional,
                    errorText: _errors['note'],
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.transactionPendingTitle),
                  subtitle: Text(context.l10n.transactionPendingHelp),
                  value: _status == TransactionStatus.pending,
                  onChanged: (v) => setState(
                    () => _status = v ? TransactionStatus.pending : TransactionStatus.cleared,
                  ),
                ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  onPressed: _saving || _scanning ? null : _save,
                  child: Text(_isEdit ? context.l10n.commonSaveChanges : context.l10n.commonSave),
                ),
                const SizedBox(height: Insets.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountDropdown({
    required String label,
    required String? value,
    required String errorKey,
    required ValueChanged<String?> onChanged,
    String? exclude,
  }) {
    final options = [
      for (final a in _selectableAccounts)
        if (a.id != exclude) a,
    ];
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$exclude'),
      initialValue: options.any((a) => a.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: _errors[errorKey]),
      items: [
        for (final a in options)
          DropdownMenuItem(
            value: a.id,
            child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _incomeSourceDropdown() {
    final sources = ref.watch(incomeSourcesProvider()).value ?? const <IncomeSource>[];
    return DropdownButtonFormField<String?>(
      key: ValueKey('sources-${sources.length}-$_incomeSourceId'),
      initialValue: sources.any((s) => s.id == _incomeSourceId) ? _incomeSourceId : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: context.l10n.transactionIncomeSource,
        helperText: sources.isEmpty ? context.l10n.transactionIncomeSourceHelp : null,
        errorText: _errors['incomeSource'],
      ),
      items: [
        DropdownMenuItem(value: null, child: Text(context.l10n.reportsNoSource)),
        for (final s in sources)
          DropdownMenuItem(value: s.id, child: Text('${s.name} · ${s.kind.label}')),
      ],
      onChanged: (id) => _applySource(sources.where((s) => s.id == id).firstOrNull),
    );
  }

  Widget _counterpartyField() {
    final isIncome = _kind == TransactionKind.income;
    final paidByTransfer = !isIncome && _paymentMethod == PaymentMethod.bankTransfer;
    final known =
        ref
            .watch(
              counterpartiesProvider(isIncome ? CounterpartyType.payer : CounterpartyType.merchant),
            )
            .value ??
        const <Counterparty>[];
    return RawAutocomplete<String>(
      textEditingController: _counterparty,
      focusNode: _counterpartyFocus,
      optionsBuilder: (value) {
        final q = value.text.trim().toLowerCase();
        if (q.isEmpty) return const [];
        return known.map((c) => c.name).where((n) => n.toLowerCase().contains(q)).take(6);
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextField(
        controller: controller,
        focusNode: focusNode,
        maxLength: 80,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: isIncome
              ? context.l10n.transactionPayer
              : paidByTransfer
              ? context.l10n.txPaidToLabel
              : context.l10n.transactionMerchant,
          errorText: _errors['counterparty'],
          counterText: '',
        ),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 2,
          borderRadius: BorderRadius.circular(Radii.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 400),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options) ListTile(title: Text(o), onTap: () => onSelected(o)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
