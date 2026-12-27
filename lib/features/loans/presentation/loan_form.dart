import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../domain/amortization.dart';
import '../domain/loan.dart';
import '../domain/loan_preview.dart';
import '../domain/loan_progress.dart';
import '../domain/loan_rate.dart';
import '../domain/loan_terms_extra.dart';
import '../providers.dart';
import 'confirm_withdrawal.dart';
import 'loan_account_fields.dart';
import 'loan_draft_reader.dart';
import 'loan_identity_fields.dart';
import 'loan_locked_notice.dart';
import 'loan_more_terms_section.dart';
import 'loan_more_terms_state.dart';
import 'loan_schedule_preview.dart';
import 'loan_terms_fields.dart';

/// Create or edit a loan. [loan] != null edits it; [installments] and
/// [payments] (of that loan) decide which fields are locked and prefill the
/// installments already paid at creation.
class LoanForm extends ConsumerStatefulWidget {
  const LoanForm({
    super.key,
    required this.accounts,
    this.loan,
    this.installments = const [],
    this.payments = const [],
    this.insurances = const [],
    this.guarantees = const [],
  });

  final List<Account> accounts;
  final Loan? loan;
  final List<LoanInstallment> installments;
  final List<LoanPayment> payments;

  /// Stored insurances and pledged savings of [loan], shown for editing.
  final List<LoanInsurance> insurances;
  final List<LoanGuarantee> guarantees;

  @override
  ConsumerState<LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends ConsumerState<LoanForm> {
  static const _formatter = MoneyFormatter();

  late LoanDirection _direction;
  late String _currency;
  late bool _openEnded;
  late InterestMethod _method;
  RateEntry _rateEntry = RateEntry.annual;
  late final LoanMoreTermsState _more;
  late LoanFrequency _frequency;
  late DateTime _startOn;
  DateTime? _firstDueOn;
  String? _paymentAccountId;
  bool _disbursement = false;

  /// Once the user picks the currency, it stops following the payment account.
  bool _currencyTouched = false;
  final _name = TextEditingController();
  final _counterparty = TextEditingController();
  final _principal = TextEditingController();
  final _rate = TextEditingController();
  final _term = TextEditingController();
  final _intervalDays = TextEditingController();
  final _disbursementAmount = TextEditingController();
  final _alreadyPaid = TextEditingController();
  final _notes = TextEditingController();
  Map<String, String> _errors = const {};
  List<PlannedInstallment> _preview = const [];
  bool _saving = false;

  bool get _isEdit => widget.loan != null;

  /// Terms are locked once an installment, extra or write-off payment exists.
  bool get _locked => widget.payments.any((p) => p.kind.isRepayment);

  bool get _interestOnly => !_openEnded && _method == InterestMethod.interestOnly;

  bool get _alreadyPaidVisible => !_openEnded && !_interestOnly && !_disbursement;

  bool get _payable => _direction == LoanDirection.payable;

  Map<String, Account> get _byId => {for (final a in widget.accounts) a.id: a};

  String get _firstDueDefault => Amortization.firstDueOnDefault(
    _frequency,
    int.tryParse(_intervalDays.text.trim()),
    LocalDates.format(_startOn),
  );

  DateTime get _firstDueShown => _firstDueOn ?? _safeDefaultDate();

  DateTime _safeDefaultDate() {
    try {
      return LocalDates.parse(_firstDueDefault);
    } on ArgumentError {
      return _startOn;
    }
  }

  @override
  void initState() {
    super.initState();
    final today = ref.read(clockProvider).now();
    _startOn = DateTime(today.year, today.month, today.day);
    _direction = LoanDirection.payable;
    _openEnded = false;
    _method = InterestMethod.french;
    _frequency = LoanFrequency.monthly;
    final active = widget.accounts.where((a) => !a.isArchived).toList();
    _currency = active.isEmpty ? 'DOP' : active.first.currencyCode;

    final l = widget.loan;
    if (l != null) {
      _direction = l.direction;
      _currency = l.currencyCode;
      _name.text = l.name;
      _counterparty.text = l.counterpartyName ?? '';
      _principal.text = _formatter.toEditableText(l.principalMinor, Currency.of(l.currencyCode));
      _openEnded = l.termCount == null && l.interestMethod != InterestMethod.interestOnly;
      _method = l.interestMethod;
      _term.text = l.termCount?.toString() ?? '';
      _frequency = l.frequency;
      _intervalDays.text = l.intervalDays?.toString() ?? '';
      // A per-period rate is shown as typed; when it no longer converts
      // exactly (the frequency changed) the annual rate is shown instead.
      final periodBp = l.rateEntry == RateEntry.perPeriod
          ? LoanRate.toPeriodBp(l.interestRateBp, l.frequency, l.intervalDays)
          : null;
      _rateEntry = periodBp == null ? RateEntry.annual : RateEntry.perPeriod;
      _rate.text = LoanProgress.rateText(periodBp ?? l.interestRateBp);
      _startOn = LocalDates.parse(l.startOn);
      final first = l.firstDueOn;
      if (first != null) _firstDueOn = LocalDates.parse(first);
      _paymentAccountId = l.paymentAccountId;
      _notes.text = l.notes ?? '';
      _currencyTouched = true;
      _disbursement = l.hasDisbursement;
      final account = l.paymentAccountId == null ? null : _byId[l.paymentAccountId];
      final foreign = l.disbursementAccountAmountMinor;
      if (_disbursement &&
          foreign != null &&
          account != null &&
          account.currencyCode != l.currencyCode) {
        _disbursementAmount.text = _formatter.toEditableText(foreign, account.currency);
      }
      // Installments paid at creation: paid, with no payment row behind them.
      final withPayment = {for (final p in widget.payments) p.installmentId};
      final prepaid = widget.installments
          .where((i) => i.status == InstallmentStatus.paid && !withPayment.contains(i.id))
          .length;
      if (prepaid > 0) _alreadyPaid.text = '$prepaid';
    } else {
      _rate.text = '0';
    }
    _more = LoanMoreTermsState(
      loan: l,
      insurances: widget.insurances,
      guarantees: widget.guarantees,
      accounts: _byId,
    );
    _preview = _computePreview();
  }

  @override
  void dispose() {
    _more.dispose();
    for (final c in [
      _name,
      _counterparty,
      _principal,
      _rate,
      _term,
      _intervalDays,
      _disbursementAmount,
      _alreadyPaid,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  LoanDraftReader get _reader => LoanDraftReader(
    id: widget.loan?.id,
    name: _name.text,
    counterparty: _counterparty.text,
    direction: _direction,
    currencyCode: _currency,
    principal: _principal.text,
    rate: _rate.text,
    rateEntry: _rateEntry,
    openEnded: _openEnded,
    method: _method,
    term: _term.text,
    frequency: _frequency,
    intervalDays: _intervalDays.text,
    startOn: _startOn,
    firstDueOn: _firstDueOn,
    paymentAccount: _paymentAccountId == null ? null : _byId[_paymentAccountId],
    disbursement: _disbursement,
    disbursementAmount: _disbursementAmount.text,
    // A hidden field must not send a stale value.
    alreadyPaid: _alreadyPaidVisible ? _alreadyPaid.text : '',
    notes: _notes.text,
    more: _more,
    accounts: _byId,
  );

  List<PlannedInstallment> _computePreview() {
    final draft = _reader.read({});
    if (draft == null) return const [];
    try {
      return LoanPreview.compute(draft);
    } on ArgumentError {
      return const [];
    }
  }

  /// Applies [change] and refreshes the schedule preview.
  void _update([VoidCallback? change]) => setState(() {
    change?.call();
    _syncClosingCost();
    _preview = _computePreview();
  });

  /// Keeps the closing cost in step with its percentage helper.
  void _syncClosingCost() {
    final currency = Currency.tryParse(_currency);
    if (currency == null) return;
    final principal = MoneyParser.parse(_principal.text, currency);
    if (principal.isOk) _more.recomputeClosing(principal.value!, currency);
  }

  /// Preview the draft costs: what is received and paid in total.
  ({int receivedMinor, int totalToPayMinor})? _cost() {
    if (!_payable || _preview.isEmpty) return null;
    final draft = _reader.read({});
    return draft == null ? null : LoanPreview.realCost(draft, _preview);
  }

  /// Asks when saving takes money out of a locked or pledged account: what
  /// is lent, or the closing cost of a loan that brings no money in. An edit
  /// that takes out no more than before, on the same day, is not asked again.
  Future<bool> _confirmOutflow(LoanDraft draft) async {
    final account = _byId[draft.paymentAccountId];
    if (account == null || _locked) return true;
    final loan = widget.loan;
    var amount = 0;
    var before = 0;
    if (!_payable && draft.recordDisbursement) {
      amount = draft.disbursementAccountAmountMinor ?? draft.principalMinor;
      if (loan != null &&
          loan.hasDisbursement &&
          loan.direction == LoanDirection.receivable &&
          (loan.disbursementAccountId ?? loan.paymentAccountId) == account.id) {
        before = loan.disbursementAccountAmountMinor ?? loan.principalMinor;
      }
    } else if (_payable && !draft.recordDisbursement && loan == null) {
      amount = draft.closingCostMinor;
    }
    if (amount == 0 || (amount <= before && draft.startOn == loan?.startOn)) return true;
    return confirmWithdrawal(
      context,
      ref,
      account: account,
      amountMinor: amount,
      on: draft.startOn,
      returnedMinor: before,
    );
  }

  Future<void> _save() async {
    final errors = <String, String>{};
    final draft = _reader.read(errors, l10n: context.l10n);
    if (draft == null) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    if (!await _confirmOutflow(draft)) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    final repo = ref.read(loanRepositoryProvider);
    final l10n = context.l10n;
    final result = _isEdit ? await repo.update(draft) : await repo.create(draft);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        // While this route leaves, every page kept alive below it would
        // show the snackbar too (duplicate Hero tags): wait for the exit.
        final messenger = ScaffoldMessenger.of(context);
        final route = ModalRoute.of(context);
        context.pop();
        final Future<void> exited = route?.completed ?? Future<void>.value();
        unawaited(
          exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.loanSaved)))),
        );
      case Err(failure: final ValidationFailure v):
        setState(() => _errors = v.fieldErrors);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  /// Errors whose field is not on screen (or has no field), shown as text.
  List<String> get _generalErrors {
    final inline = <String>{
      'name', 'principal', 'rate', 'currency', 'paymentAccount', 'fxRate', //
      ...LoanMoreTermsSection.errorKeys,
      if (!_openEnded) ...['term', 'method', 'firstDueOn'],
      if (_frequency == LoanFrequency.custom) 'intervalDays',
      if (_alreadyPaidVisible) 'alreadyPaid',
      if (_disbursement) 'disbursementAmount',
    };
    return [
      for (final e in _errors.entries)
        if (!inline.contains(e.key)) e.value,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final options = [
      for (final a in widget.accounts)
        if (!a.isArchived || a.id == _paymentAccountId) a,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l10n.loanFormEdit : l10n.loanFormNew)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_locked) ...[const LoanLockedNotice(), formGap],
                LoanIdentityFields(
                  direction: _direction,
                  onDirection: _locked ? null : (d) => _update(() => _direction = d),
                  name: _name,
                  counterparty: _counterparty,
                  errors: _errors,
                ),
                LoanTermsFields(
                  locked: _locked,
                  errors: _errors,
                  currencyCode: _currency,
                  onCurrency: (c) => _update(() {
                    _currency = c;
                    _currencyTouched = true;
                  }),
                  principal: _principal,
                  rate: _rate,
                  rateEntry: _rateEntry,
                  onRateEntry: (e) => _update(() => _rateEntry = e),
                  term: _term,
                  intervalDays: _intervalDays,
                  openEnded: _openEnded,
                  onOpenEnded: (v) => _update(() => _openEnded = v),
                  method: _method,
                  onMethod: (m) => _update(() => _method = m),
                  frequency: _frequency,
                  onFrequency: (f) => _update(() => _frequency = f),
                  startOn: _startOn,
                  onStartOn: (d) => _update(() => _startOn = d),
                  firstDueOn: _firstDueShown,
                  onFirstDueOn: (d) => _update(() => _firstDueOn = d),
                  onChanged: _update,
                ),
                formGap,
                LoanAccountFields(
                  accounts: options,
                  accountId: _paymentAccountId,
                  onAccount: (id) => _update(() {
                    _paymentAccountId = id;
                    final picked = id == null ? null : _byId[id];
                    if (picked != null && !_currencyTouched) _currency = picked.currencyCode;
                  }),
                  loanCurrency: _currency,
                  disbursement: _disbursement,
                  disbursementEnabled: !_locked,
                  onDisbursement: (v) => _update(() => _disbursement = v),
                  disbursementAmount: _disbursementAmount,
                  alreadyPaid: _alreadyPaid,
                  showAlreadyPaid: !_openEnded && !_interestOnly,
                  alreadyPaidEnabled: !_isEdit,
                  errors: _errors,
                  onChanged: _update,
                ),
                formGap,
                LoanMoreTermsSection(
                  state: _more,
                  payable: _payable,
                  termsLocked: _locked,
                  closingLocked: _isEdit,
                  currencyCode: _currency,
                  startOn: _startOn,
                  savingsAccounts: [
                    for (final a in widget.accounts)
                      if (a.type == AccountType.savings && !a.isArchived) a,
                  ],
                  errors: _errors,
                  onChanged: _update,
                ),
                formGap,
                TextField(
                  key: const ValueKey('loan-notes'),
                  controller: _notes,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.loanFormNotes),
                ),
                const SizedBox(height: Insets.xl),
                LoanSchedulePreview(rows: _preview, currencyCode: _currency, cost: _cost()),
                for (final message in _generalErrors)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.sm),
                    child: Text(message, style: TextStyle(color: colors.error)),
                  ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  key: const ValueKey('loan-save'),
                  onPressed: _saving ? null : _save,
                  child: Text(_isEdit ? l10n.loanFormSaveChanges : l10n.loanFormSave),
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
