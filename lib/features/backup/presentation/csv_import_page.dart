import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../settings/providers.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../data/csv_service.dart';
import '../domain/csv_import.dart';
import '../providers.dart';
import 'file_io.dart';

/// Bank statement import: pick a CSV, map its columns, review, import.
/// Nothing is saved until the user confirms the preview.
class CsvImportPage extends ConsumerStatefulWidget {
  const CsvImportPage({super.key});

  @override
  ConsumerState<CsvImportPage> createState() => _CsvImportPageState();
}

class _CsvImportPageState extends ConsumerState<CsvImportPage> {
  List<List<String>>? _rows;
  String? _accountId;
  bool _hasHeader = true;
  int _dateCol = 0;
  CsvDateFormat _dateFormat = CsvDateFormat.dmy;
  int? _descCol;
  CsvAmountMode _mode = CsvAmountMode.signed;
  int? _amountCol;
  int? _debitCol;
  int? _creditCol;
  bool _invert = false;
  String _decimal = '.';
  final _rate = TextEditingController();
  Set<String> _duplicates = const {};
  bool _busy = false;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  int get _columnCount =>
      _rows == null ? 0 : _rows!.take(50).fold(0, (m, r) => r.length > m ? r.length : m);

  String _columnName(int i) {
    final header = _hasHeader && _rows!.isNotEmpty && i < _rows!.first.length
        ? _rows!.first[i].trim()
        : '';
    return header.isEmpty ? context.l10n.csvColumn(i + 1) : '${i + 1}. $header';
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final text = await ref.read(fileIoProvider).pickText(['csv', 'txt']);
      if (text == null) return;
      switch (CsvService.parse(text)) {
        case Ok(value: final rows):
          _rows = rows;
          _guessColumns();
          await _refreshDuplicates();
        case Err(:final failure):
          if (mounted) handleFailure(context, failure);
      }
    } on FormatException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _guessColumns() {
    final header = _rows!.first.map((h) => h.toLowerCase()).toList();
    int? find(List<String> words) {
      for (var i = 0; i < header.length; i++) {
        if (words.any(header[i].contains)) return i;
      }
      return null;
    }

    _dateCol = find(['fecha', 'date']) ?? 0;
    _descCol = find(['desc', 'detalle', 'concepto', 'referencia', 'memo']);
    _amountCol = find(['monto', 'importe', 'amount', 'valor']);
    _debitCol = find(['débito', 'debito', 'cargo', 'retiro', 'debit']);
    _creditCol = find(['crédito', 'credito', 'abono', 'depósito', 'deposito', 'credit']);
    if (_amountCol == null && _debitCol != null && _creditCol != null) {
      _mode = CsvAmountMode.debitCredit;
    }
    _amountCol ??= header.length > 2 ? header.length - 1 : null;
  }

  Account? _account(List<AccountWithBalance> accounts) =>
      accounts.where((a) => a.account.id == _accountId).firstOrNull?.account;

  List<CsvRowResult> _plan(Account account) => CsvImportPlanner.plan(
    _rows!,
    CsvMapping(
      accountId: account.id,
      currency: account.currency,
      dateColumn: _dateCol,
      dateFormat: _dateFormat,
      descriptionColumn: _descCol,
      amountMode: _mode,
      amountColumn: _amountCol,
      debitColumn: _debitCol,
      creditColumn: _creditCol,
      invertSign: _invert,
      decimalSeparator: _decimal,
      hasHeader: _hasHeader,
    ),
  );

  Future<void> _refreshDuplicates() async {
    final accounts = ref.read(accountsProvider()).value ?? const [];
    final account = _account(accounts);
    if (_rows == null || account == null) return;
    final dups = await ref.read(csvServiceProvider).duplicatesOf(_plan(account));
    if (mounted) setState(() => _duplicates = dups);
  }

  void _update(VoidCallback change) {
    setState(change);
    _refreshDuplicates();
  }

  Future<void> _import(Account account, String base) async {
    int? rate;
    if (account.currencyCode != base) {
      final parsed = FxConverter.parseRate(_rate.text);
      if (!parsed.isOk) {
        showMessage(context, context.l10n.csvRateMissing(account.currencyCode, base));
        return;
      }
      rate = parsed.value;
    }
    setState(() => _busy = true);
    final outcome = await ref.read(csvServiceProvider).import(_plan(account), fxRateE8: rate);
    if (!mounted) return;
    setState(() => _busy = false);
    context.pop();
    showMessage(
      context,
      context.l10n.csvImportResult(outcome.imported, outcome.duplicates, outcome.failed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = (ref.watch(accountsProvider()).value ?? const <AccountWithBalance>[]);
    final base = ref.watch(appSettingsProvider).value?.baseCurrency ?? 'DOP';
    final account = _account(accounts);
    final text = Theme.of(context).textTheme;
    final colors = context.finanColors;
    final plan = (_rows != null && account != null) ? _plan(account) : const <CsvRowResult>[];
    final valid = plan.where((r) => r.isOk && !_duplicates.contains(r.externalRef)).length;
    final errors = plan.where((r) => !r.isOk).length;
    final dupCount = plan.where((r) => r.isOk && _duplicates.contains(r.externalRef)).length;

    DropdownButtonFormField<int?> columnPicker(
      String label,
      int? value,
      ValueChanged<int?> onChanged, {
      bool optional = false,
    }) => DropdownButtonFormField<int?>(
      key: ValueKey('$label-$_hasHeader-$_columnCount-$value'),
      isExpanded: true,
      initialValue: value != null && value < _columnCount ? value : null,
      decoration: InputDecoration(labelText: label),
      items: [
        if (optional) DropdownMenuItem(value: null, child: Text(context.l10n.commonNone)),
        for (var i = 0; i < _columnCount; i++)
          DropdownMenuItem(
            value: i,
            child: Text(_columnName(i), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => _update(() => onChanged(v)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.csvImportTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _rows == null ? context.l10n.csvPickFile : context.l10n.csvPickAnotherFile,
                  ),
                ),
                if (_rows == null) ...[
                  const SizedBox(height: Insets.lg),
                  Text(context.l10n.csvIntro, style: text.bodySmall),
                ] else ...[
                  SectionLabel(context.l10n.commonAccount),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _accountId,
                    decoration: InputDecoration(labelText: context.l10n.csvTargetAccount),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(
                          value: a.account.id,
                          child: Text('${a.account.name} · ${a.account.currencyCode}'),
                        ),
                    ],
                    onChanged: (id) => _update(() => _accountId = id),
                  ),
                  if (account != null && account.currencyCode != base) ...[
                    formGap,
                    TextField(
                      controller: _rate,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.l10n.commonRateFromTo(account.currencyCode, base),
                      ),
                    ),
                  ],
                  SectionLabel(context.l10n.csvColumns),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.csvHasHeader),
                    value: _hasHeader,
                    onChanged: (v) => _update(() => _hasHeader = v),
                  ),
                  columnPicker(context.l10n.commonDate, _dateCol, (v) => _dateCol = v ?? 0),
                  formGap,
                  DropdownButtonFormField<CsvDateFormat>(
                    isExpanded: true,
                    initialValue: _dateFormat,
                    decoration: InputDecoration(labelText: context.l10n.csvDateFormat),
                    items: [
                      for (final f in CsvDateFormat.values)
                        DropdownMenuItem(value: f, child: Text(f.label)),
                    ],
                    onChanged: (f) => _update(() => _dateFormat = f ?? _dateFormat),
                  ),
                  formGap,
                  columnPicker(
                    context.l10n.commonDescription,
                    _descCol,
                    (v) => _descCol = v,
                    optional: true,
                  ),
                  formGap,
                  SegmentedButton<CsvAmountMode>(
                    showSelectedIcon: false,
                    segments: [
                      for (final m in CsvAmountMode.values)
                        ButtonSegment(value: m, label: Text(m.label)),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => _update(() => _mode = s.first),
                  ),
                  formGap,
                  if (_mode == CsvAmountMode.signed)
                    columnPicker(context.l10n.commonAmount, _amountCol, (v) => _amountCol = v)
                  else ...[
                    columnPicker(context.l10n.csvDebit, _debitCol, (v) => _debitCol = v),
                    formGap,
                    columnPicker(context.l10n.csvCredit, _creditCol, (v) => _creditCol = v),
                  ],
                  formGap,
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _decimal,
                    decoration: InputDecoration(labelText: context.l10n.csvDecimalSeparator),
                    items: [
                      DropdownMenuItem(value: '.', child: Text(context.l10n.csvDecimalPoint)),
                      DropdownMenuItem(value: ',', child: Text(context.l10n.csvDecimalComma)),
                    ],
                    onChanged: (v) => _update(() => _decimal = v ?? _decimal),
                  ),
                  if (_mode == CsvAmountMode.signed)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.csvInvertSign),
                      subtitle: Text(context.l10n.csvInvertSignHelp),
                      value: _invert,
                      onChanged: (v) => _update(() => _invert = v),
                    ),
                  SectionLabel(context.l10n.csvPreview),
                  if (account == null)
                    Text(context.l10n.csvPreviewNeedsAccount, style: text.bodySmall)
                  else ...[
                    Text(
                      context.l10n.csvPreviewSummary(valid, dupCount, errors),
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: Insets.sm),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final r in plan.take(40))
                            ListTile(
                              dense: true,
                              leading: Text('${r.line}', style: text.labelSmall),
                              title: Text(
                                r.isOk
                                    ? (r.draft!.description.isEmpty
                                          ? context.l10n.inboxNoDescription
                                          : r.draft!.description)
                                    : r.error!,
                                style: r.isOk ? null : TextStyle(color: colors.error),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: r.isOk
                                  ? Text(
                                      [
                                        LocalDates.short(r.draft!.occurredAt),
                                        if (_duplicates.contains(r.externalRef))
                                          context.l10n.csvAlreadyImported,
                                      ].join(' · '),
                                    )
                                  : null,
                              trailing: r.isOk
                                  ? AmountText(
                                      r.draft!.amountMinor,
                                      account.currencyCode,
                                      tone: r.draft!.kind == TransactionKind.income
                                          ? AmountTone.income
                                          : AmountTone.expense,
                                    )
                                  : Icon(Icons.error_outline, color: colors.error, size: 18),
                            ),
                        ],
                      ),
                    ),
                    if (plan.length > 40)
                      Padding(
                        padding: const EdgeInsets.only(top: Insets.sm),
                        child: Text(
                          context.l10n.csvMoreLines(plan.length - 40),
                          style: text.bodySmall,
                        ),
                      ),
                    const SizedBox(height: Insets.xl),
                    FilledButton(
                      onPressed: valid == 0 || _busy ? null : () => _import(account, base),
                      child: Text(context.l10n.csvImportAction(valid)),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
