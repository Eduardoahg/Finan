import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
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
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../loans/domain/amortization.dart';
import '../../loans/domain/card_plan_kind.dart';
import '../../loans/domain/loan.dart';
import '../../loans/domain/loan_preview.dart';
import '../../loans/domain/loan_progress.dart';
import '../../loans/domain/loan_rate.dart';
import '../../loans/presentation/loan_schedule_preview.dart';
import '../../loans/providers.dart';
import '../../settings/providers.dart';

/// Create ([loanId] null) or edit a plan of the card [cardAccountId]: an
/// installment purchase or an extra financing. Card plans are only edited
/// here; the generic loan form does not send the plan fields.
class CardPlanFormPage extends ConsumerWidget {
  const CardPlanFormPage({super.key, required this.cardAccountId, this.loanId});

  final String cardAccountId;
  final String? loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value;
    if (accounts == null) return loading;
    final list = [for (final a in accounts) a.account];
    final card = list.where((a) => a.id == cardAccountId && a.isCreditCard).firstOrNull;

    final id = loanId;
    Loan? loan;
    var locked = false;
    if (id != null) {
      final loaded = ref.watch(loanProvider(id));
      final payments = ref.watch(loanPaymentsProvider(id)).value;
      if (loaded.isLoading || payments == null) return loading;
      loan = loaded.value;
      // Same rule as the repository: any non-disbursement payment locks the
      // amount, the dates and the terms.
      locked = payments.any((p) => p.kind != LoanPaymentKind.disbursement);
    }
    if (card == null || (id != null && (loan == null || loan.cardAccountId != card.id))) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.loanNotFound)),
      );
    }
    // Keyed so the form is built once per plan, not on every stream emission.
    return _CardPlanForm(
      key: ValueKey(id ?? 'new-$cardAccountId'),
      card: card,
      accounts: list,
      loan: loan,
      locked: locked,
    );
  }
}

class _CardPlanForm extends ConsumerStatefulWidget {
  const _CardPlanForm({
    super.key,
    required this.card,
    required this.accounts,
    required this.loan,
    required this.locked,
  });

  final Account card;
  final List<Account> accounts;
  final Loan? loan;

  /// The plan has charged installments: amount, dates and terms are fixed.
  final bool locked;

  @override
  ConsumerState<_CardPlanForm> createState() => _CardPlanFormState();
}

class _CardPlanFormState extends ConsumerState<_CardPlanForm> {
  static const _formatter = MoneyFormatter();

  CardPlanKind _kind = CardPlanKind.installmentPurchase;
  RateEntry _rateEntry = RateEntry.perPeriod;
  late DateTime _today;
  late DateTime _startOn;

  /// Extra financing: the user's choice of "money already received" (no
  /// disbursement recorded); null follows the start date.
  bool? _receivedChoice;
  DateTime? _firstDueOn;
  String? _destinationId;
  String? _categoryId;
  final _name = TextEditingController();
  final _principal = TextEditingController();
  final _term = TextEditingController();
  final _rate = TextEditingController(text: '0');
  final _destinationAmount = TextEditingController();
  final _alreadyPaid = TextEditingController();
  Map<String, String> _errors = const {};
  bool _missingRate = false;
  bool _saving = false;
  List<PlannedInstallment> _preview = const [];

  bool get _isEdit => widget.loan != null;
  bool get _locked => widget.locked;
  bool get _extra => _kind == CardPlanKind.extraFinancing;

  /// Extra financing received before the app: no disbursement is recorded
  /// (the accounts' balances already include it). Defaults to received for
  /// a plan that started before today.
  bool get _received => _receivedChoice ?? _startOn.isBefore(_today);

  /// New plans without a recorded disbursement may start with installments
  /// already paid: installment purchases and received extra financing.
  bool get _alreadyPaidVisible => !_isEdit && (!_extra || _received);

  Currency get _currency => widget.card.currency;

  Account? get _destination => widget.accounts.where((a) => a.id == _destinationId).firstOrNull;

  bool get _destinationForeign {
    final d = _destination;
    return d != null && d.currencyCode != widget.card.currencyCode;
  }

  @override
  void initState() {
    super.initState();
    final today = ref.read(clockProvider).now();
    _today = DateTime(today.year, today.month, today.day);
    _startOn = _today;
    final l = widget.loan;
    if (l != null) {
      _kind = l.cardPlanKind ?? CardPlanKind.installmentPurchase;
      _receivedChoice = !l.hasDisbursement;
      _name.text = l.name;
      _principal.text = _formatter.toEditableText(l.principalMinor, _currency);
      _term.text = l.termCount?.toString() ?? '';
      final periodBp = l.rateEntry == RateEntry.perPeriod
          ? LoanRate.toPeriodBp(l.interestRateBp, l.frequency, l.intervalDays)
          : null;
      _rateEntry = periodBp == null ? RateEntry.annual : RateEntry.perPeriod;
      _rate.text = LoanProgress.rateText(periodBp ?? l.interestRateBp);
      _startOn = LocalDates.parse(l.startOn);
      final first = l.firstDueOn;
      if (first != null) _firstDueOn = LocalDates.parse(first);
      _destinationId = l.disbursementAccountId;
      _categoryId = l.purchaseCategoryId;
      final foreign = l.disbursementAccountAmountMinor;
      final destination = _destination;
      if (foreign != null && destination != null && _destinationForeign) {
        _destinationAmount.text = _formatter.toEditableText(foreign, destination.currency);
      }
    }
    _preview = _computePreview();
  }

  @override
  void dispose() {
    for (final c in [_name, _principal, _term, _rate, _destinationAmount, _alreadyPaid]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime get _firstDueShown {
    final chosen = _firstDueOn;
    if (chosen != null) return chosen;
    return LocalDates.parse(
      Amortization.firstDueOnDefault(LoanFrequency.monthly, null, LocalDates.format(_startOn)),
    );
  }

  /// Builds the draft. With [errors] null (preview) malformed fields fall
  /// back to neutral values; otherwise they are recorded and null returned.
  LoanDraft? _draft(Map<String, String>? errors) {
    final strict = errors != null;
    final loan = widget.loan;

    final name = _name.text.trim();
    if (strict && name.isEmpty) errors['name'] = context.l10n.cardPlanFormNameRequired;

    // Locked terms are sent exactly as stored: the repository refuses any
    // change to them once the plan has charged installments.
    final principal = MoneyParser.parse(_principal.text, _currency);
    if (strict && !_locked && !principal.isOk) errors['principal'] = principal.message!;

    var rateBp = 0;
    if (_rate.text.trim().isNotEmpty) {
      // Scale 2: "1.5" -> 150 bp, never through a double.
      final parsed = DecimalParser.parseScaled(_rate.text, 2);
      if (parsed.isOk) {
        rateBp = parsed.value!;
      } else if (strict && !_locked) {
        errors['rate'] = context.l10n.loanFormInvalidRate;
      }
    }
    if (_rateEntry == RateEntry.perPeriod) {
      final annual = LoanRate.toAnnualBp(rateBp, LoanFrequency.monthly, null);
      if (annual == null) {
        if (strict && !_locked) errors['rate'] = context.l10n.loanFormRateNotExact;
        if (!strict) return null;
      } else {
        rateBp = annual;
      }
    }

    final term = int.tryParse(_term.text.trim());
    if (strict && !_locked && (term == null || term <= 0)) {
      errors['term'] = context.l10n.loanFormInvalidTerm;
    }
    final paidText = _alreadyPaid.text.trim();
    final alreadyPaid = !_alreadyPaidVisible || paidText.isEmpty ? 0 : int.tryParse(paidText);
    if (strict && alreadyPaid == null) errors['alreadyPaid'] = context.l10n.loanFormInvalidTerm;

    int? destinationAmount;
    final disburse = _extra && !_received;
    if (disburse) {
      if (strict && _destinationId == null && !_locked) {
        errors['disbursementAccount'] = context.l10n.cardPlanFormDestinationRequired;
      }
      final destination = _destination;
      if (destination != null && _destinationForeign) {
        final parsed = MoneyParser.parse(_destinationAmount.text, destination.currency);
        if (parsed.isOk) {
          destinationAmount = parsed.value;
        } else if (strict && !_locked) {
          errors['disbursementAmount'] = parsed.message!;
        }
      }
    } else if (!_extra && strict && _categoryId == null) {
      errors['purchaseCategory'] = context.l10n.cardPlanFormCategoryRequired;
    }
    if (strict && errors.isNotEmpty) return null;

    final first = _firstDueOn;
    final draft = LoanDraft(
      id: loan?.id,
      name: name,
      direction: LoanDirection.payable,
      counterpartyName: loan?.counterpartyName,
      currencyCode: widget.card.currencyCode,
      principalMinor: principal.value ?? 0,
      interestRateBp: rateBp,
      interestMethod: rateBp == 0 ? InterestMethod.none : InterestMethod.french,
      termCount: term ?? 0,
      frequency: LoanFrequency.monthly,
      startOn: LocalDates.format(_startOn),
      firstDueOn: first == null ? null : LocalDates.format(first),
      paymentAccountId: widget.card.id,
      notes: loan?.notes,
      recordDisbursement: disburse,
      disbursementAccountAmountMinor: destinationAmount,
      alreadyPaidCount: alreadyPaid ?? 0,
      rateEntry: _rateEntry,
      cardAccountId: widget.card.id,
      cardPlanKind: _kind,
      disbursementAccountId: disburse ? _destinationId : null,
      purchaseCategoryId: _extra ? null : _categoryId,
    );
    if (loan == null || !_locked) return draft;
    return draft.copyWith(
      principalMinor: loan.principalMinor,
      interestRateBp: loan.interestRateBp,
      interestMethod: loan.interestMethod,
      termCount: loan.termCount,
      frequency: loan.frequency,
      intervalDays: loan.intervalDays,
      startOn: loan.startOn,
      firstDueOn: loan.firstDueOn,
      rateEntry: loan.rateEntry,
      disbursementAccountId: loan.disbursementAccountId,
      disbursementAccountAmountMinor: loan.disbursementAccountAmountMinor,
    );
  }

  List<PlannedInstallment> _computePreview() {
    final draft = _draft(null);
    if (draft == null || (draft.termCount ?? 0) <= 0 || draft.principalMinor <= 0) {
      return const [];
    }
    try {
      return LoanPreview.compute(draft);
    } on ArgumentError {
      return const [];
    }
  }

  void _update([VoidCallback? change]) => setState(() {
    change?.call();
    _preview = _computePreview();
  });

  Future<void> _save() async {
    final errors = <String, String>{};
    final draft = _draft(errors);
    if (draft == null) {
      setState(() {
        _errors = errors;
        _missingRate = false;
      });
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
      _missingRate = false;
    });
    final repo = ref.read(loanRepositoryProvider);
    final l10n = context.l10n;
    final result = _isEdit ? await repo.update(draft) : await repo.create(draft);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        // Wait for the exit: pages kept alive below would show the snackbar
        // too (duplicate Hero tags).
        final messenger = ScaffoldMessenger.of(context);
        final route = ModalRoute.of(context);
        context.pop();
        final Future<void> exited = route?.completed ?? Future<void>.value();
        unawaited(
          exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.cardPlanSaved)))),
        );
      case Err(failure: final ValidationFailure v):
        setState(() {
          // A missing stored rate gets its own explanation (never invented).
          _missingRate = v.fieldErrors.containsKey('fxRate');
          _errors = {
            for (final e in v.fieldErrors.entries)
              if (e.key != 'fxRate') e.key: e.value,
          };
        });
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  static const _inlineKeys = {
    'name',
    'principal',
    'rate',
    'term',
    'method',
    'firstDueOn',
    'disbursementAccount',
    'disbursementAmount',
    'purchaseCategory',
    'alreadyPaid',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final enabled = !_locked;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final general = [
      for (final e in _errors.entries)
        if (!_inlineKeys.contains(e.key)) e.value,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l10n.cardPlanFormEdit : l10n.cardPlanFormNew)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_locked) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.md),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline),
                          const SizedBox(width: Insets.md),
                          Expanded(child: Text(l10n.cardPlanFormLocked)),
                        ],
                      ),
                    ),
                  ),
                  formGap,
                ],
                Text('${widget.card.name} · ${widget.card.currencyCode}', style: text.bodySmall),
                formGap,
                // The kind never changes after creation.
                SegmentedButton<CardPlanKind>(
                  key: const ValueKey('card-plan-kind'),
                  segments: [
                    ButtonSegment(
                      value: CardPlanKind.installmentPurchase,
                      label: Text(l10n.cardPlanKindInstallmentPurchase),
                    ),
                    ButtonSegment(
                      value: CardPlanKind.extraFinancing,
                      label: Text(l10n.cardPlanKindExtraFinancing),
                    ),
                  ],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: _isEdit ? null : (s) => _update(() => _kind = s.first),
                ),
                formGap,
                TextField(
                  key: const ValueKey('card-plan-name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.cardPlanFormName,
                    hintText: l10n.cardPlanFormNameHint,
                    errorText: _errors['name'],
                  ),
                ),
                formGap,
                AmountField(
                  key: const ValueKey('card-plan-principal'),
                  controller: _principal,
                  currency: _currency,
                  label: l10n.cardPlanFormPrincipal,
                  errorText: _errors['principal'],
                  enabled: enabled,
                  onChanged: (_) => _update(),
                ),
                formGap,
                TextField(
                  key: const ValueKey('card-plan-term'),
                  controller: _term,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _update(),
                  decoration: InputDecoration(
                    labelText: l10n.cardPlanFormTerm,
                    errorText: _errors['term'] ?? _errors['method'],
                  ),
                ),
                formGap,
                SegmentedButton<RateEntry>(
                  key: const ValueKey('card-plan-rate-entry'),
                  segments: [
                    ButtonSegment(
                      value: RateEntry.perPeriod,
                      label: Text(l10n.cardPlanFormRateMonthly),
                    ),
                    ButtonSegment(
                      value: RateEntry.annual,
                      label: Text(l10n.cardPlanFormRateAnnual),
                    ),
                  ],
                  selected: {_rateEntry},
                  showSelectedIcon: false,
                  onSelectionChanged: enabled ? (s) => _update(() => _rateEntry = s.first) : null,
                ),
                formGap,
                TextField(
                  key: const ValueKey('card-plan-rate'),
                  controller: _rate,
                  enabled: enabled,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => _update(),
                  decoration: InputDecoration(
                    labelText: _rateEntry == RateEntry.perPeriod
                        ? l10n.cardPlanFormRateMonthlyField
                        : l10n.cardPlanFormRateAnnualField,
                    helperText: l10n.cardPlanFormRateHint,
                    suffixText: '%',
                    errorText: _errors['rate'],
                  ),
                ),
                formGap,
                IgnorePointer(
                  ignoring: !enabled,
                  child: DateField(
                    label: l10n.cardPlanFormStartOn,
                    value: _startOn,
                    onChanged: (d) => _update(() => _startOn = d),
                  ),
                ),
                formGap,
                IgnorePointer(
                  ignoring: !enabled,
                  child: DateField(
                    label: l10n.cardPlanFormFirstDueOn,
                    value: _firstDueShown,
                    errorText: _errors['firstDueOn'],
                    onChanged: (d) => _update(() => _firstDueOn = d),
                  ),
                ),
                formGap,
                if (_extra) ...[
                  SwitchListTile(
                    key: const ValueKey('card-plan-received'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.cardPlanFormReceived),
                    subtitle: Text(l10n.cardPlanFormReceivedHint),
                    value: _received,
                    // Fixed once created: it decides the stored disbursement.
                    onChanged: _isEdit ? null : (v) => _update(() => _receivedChoice = v),
                  ),
                  if (!_received) ...[formGap, ..._destinationFields(l10n, enabled)],
                ] else
                  _categoryField(l10n),
                if (_alreadyPaidVisible) ...[
                  formGap,
                  TextField(
                    key: const ValueKey('card-plan-already-paid'),
                    controller: _alreadyPaid,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _update(),
                    decoration: InputDecoration(
                      labelText: l10n.loanFormAlreadyPaid,
                      helperText: l10n.loanFormAlreadyPaidHint,
                      errorText: _errors['alreadyPaid'],
                    ),
                  ),
                ],
                const SizedBox(height: Insets.xl),
                LoanSchedulePreview(rows: _preview, currencyCode: widget.card.currencyCode),
                if (_missingRate && base != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.md),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(Insets.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.currency_exchange, color: colors.warning),
                                const SizedBox(width: Insets.md),
                                Expanded(
                                  child: Text(
                                    l10n.cardPlanFormMissingRate(
                                      widget.card.currencyCode,
                                      base,
                                      LocalDates.short(_startOn),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => context.push(Routes.exchangeRates),
                                child: Text(l10n.cardPlanFormAddRate),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                for (final message in general)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.sm),
                    child: Text(message, style: TextStyle(color: colors.error)),
                  ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  key: const ValueKey('card-plan-save'),
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.cardPlanFormSave),
                ),
                const SizedBox(height: Insets.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _destinationFields(AppLocalizations l10n, bool enabled) {
    final options = [
      for (final a in widget.accounts)
        if (a.id != widget.card.id && (!a.isArchived || a.id == _destinationId)) a,
    ];
    final destination = _destination;
    return [
      DropdownButtonFormField<String>(
        key: const ValueKey('card-plan-destination'),
        initialValue: _destinationId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: l10n.cardPlanFormDestination,
          errorText: _errors['disbursementAccount'],
        ),
        items: [
          for (final a in options)
            DropdownMenuItem(
              value: a.id,
              child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: enabled ? (id) => _update(() => _destinationId = id) : null,
      ),
      if (destination != null && _destinationForeign) ...[
        formGap,
        AmountField(
          key: const ValueKey('card-plan-destination-amount'),
          controller: _destinationAmount,
          currency: destination.currency,
          label: l10n.cardPlanFormDestinationAmount(destination.currencyCode),
          errorText: _errors['disbursementAmount'],
          enabled: enabled,
        ),
      ],
    ];
  }

  Widget _categoryField(AppLocalizations l10n) {
    final categories =
        ref.watch(categoriesProvider(kind: CategoryKind.expense)).value ?? const <Category>[];
    final roots = categories.where((c) => c.isRoot).toList();
    return DropdownButtonFormField<String>(
      key: const ValueKey('card-plan-category'),
      initialValue: _categoryId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: l10n.cardPlanFormCategory,
        errorText: _errors['purchaseCategory'],
      ),
      items: [
        for (final root in roots) ...[
          DropdownMenuItem(value: root.id, child: Text(root.name)),
          for (final child in categories.where((c) => c.parentId == root.id))
            DropdownMenuItem(
              value: child.id,
              child: Padding(
                padding: const EdgeInsets.only(left: Insets.lg),
                child: Text(child.name),
              ),
            ),
        ],
      ],
      onChanged: (id) => _update(() => _categoryId = id),
    );
  }
}
