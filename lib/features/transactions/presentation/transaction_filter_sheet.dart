import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../categories/providers.dart';
import '../../income_sources/providers.dart';
import '../../settings/providers.dart';
import '../domain/transaction_entry.dart';
import '../domain/transaction_filter.dart';
import '../domain/transaction_validator.dart';
import '../providers.dart';

/// Opens the filter editor: a bottom sheet on phones, a dialog elsewhere.
Future<void> showTransactionFilters(BuildContext context) {
  final compact = MediaQuery.sizeOf(context).width < Breakpoints.medium;
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          const FractionallySizedBox(heightFactor: 0.9, child: TransactionFilterPanel()),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: const TransactionFilterPanel(),
      ),
    ),
  );
}

/// Edits a draft copy of the active filter; applies it on confirm.
class TransactionFilterPanel extends ConsumerStatefulWidget {
  const TransactionFilterPanel({super.key});

  @override
  ConsumerState<TransactionFilterPanel> createState() => _TransactionFilterPanelState();
}

class _TransactionFilterPanelState extends ConsumerState<TransactionFilterPanel> {
  late TransactionFilter _draft = ref.read(activeTransactionFilterProvider);
  late final _counterparty = TextEditingController(text: _draft.counterparty ?? '');
  late final _tags = TextEditingController(text: _draft.tags.join(', '));
  final _min = TextEditingController();
  final _max = TextEditingController();
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final base = Currency.tryParse(ref.read(appSettingsProvider).value?.baseCurrency ?? '');
    if (base != null) {
      const plain = MoneyFormatter(groupSeparator: '');
      if (_draft.minBaseMinor != null) {
        _min.text = plain.formatNumber(_draft.minBaseMinor!, base.exponent);
      }
      if (_draft.maxBaseMinor != null) {
        _max.text = plain.formatNumber(_draft.maxBaseMinor!, base.exponent);
      }
    }
  }

  @override
  void dispose() {
    _counterparty.dispose();
    _tags.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Set<T> _toggle<T>(Set<T> set, T value, bool selected) =>
      selected ? {...set, value} : ({...set}..remove(value));

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _draft.from != null && _draft.to != null
          ? DateTimeRange(start: _draft.from!, end: _draft.to!)
          : null,
    );
    if (range != null) setState(() => _draft = _draft.copyWith(from: range.start, to: range.end));
  }

  void _apply(Currency base) {
    int? parse(String text) {
      if (text.trim().isEmpty) return null;
      final r = MoneyParser.parse(text, base);
      return r.isOk ? r.value!.abs() : -1;
    }

    final min = parse(_min.text);
    final max = parse(_max.text);
    if (min == -1 || max == -1 || (min != null && max != null && min > max)) {
      setState(() => _amountError = context.l10n.filterAmountRangeInvalid);
      return;
    }
    final counterparty = _counterparty.text.trim();
    ref
        .read(activeTransactionFilterProvider.notifier)
        .set(
          _draft.copyWith(
            counterparty: counterparty.isEmpty ? null : counterparty,
            tags: TransactionValidator.parseTags(_tags.text).toSet(),
            minBaseMinor: min,
            maxBaseMinor: max,
          ),
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value ?? const [];
    final categories = (ref.watch(categoriesProvider()).value ?? const [])
        .where((c) => c.parentId == null)
        .toList();
    final sources = ref.watch(incomeSourcesByIdProvider).values.toList();
    final base = Currency.tryParse(ref.watch(appSettingsProvider).value?.baseCurrency ?? '');
    if (base == null) return const SizedBox.shrink();

    Widget chips<T>(
      Iterable<T> values,
      Set<T> selected,
      String Function(T) label,
      ValueChanged<Set<T>> onChanged,
    ) => Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        for (final v in values)
          FilterChip(
            label: Text(label(v)),
            selected: selected.contains(v),
            onSelected: (s) => setState(() => onChanged(_toggle(selected, v, s))),
          ),
      ],
    );

    final rangeLabel = _draft.from == null
        ? context.l10n.filterAnyDate
        : '${LocalDates.short(_draft.from!)} – ${LocalDates.short(_draft.to ?? _draft.from!)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Insets.xl, Insets.lg, Insets.sm, 0),
          child: Row(
            children: [
              Expanded(child: Text(context.l10n.commonFilters, style: text.titleLarge)),
              TextButton(
                onPressed: () => setState(() {
                  _draft = TransactionFilter(text: _draft.text);
                  _counterparty.clear();
                  _tags.clear();
                  _min.clear();
                  _max.clear();
                  _amountError = null;
                }),
                child: Text(context.l10n.filterClear),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: Insets.xl),
            children: [
              SectionLabel(context.l10n.commonDate),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickRange,
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(rangeLabel),
                    ),
                  ),
                  if (_draft.from != null)
                    IconButton(
                      tooltip: context.l10n.filterClearDates,
                      icon: const Icon(Icons.close),
                      onPressed: () =>
                          setState(() => _draft = _draft.copyWith(from: null, to: null)),
                    ),
                ],
              ),
              SectionLabel(context.l10n.commonType),
              chips(
                TransactionKind.values,
                _draft.kinds,
                (k) => k.label,
                (s) => _draft = _draft.copyWith(kinds: s),
              ),
              if (accounts.isNotEmpty) ...[
                SectionLabel(context.l10n.navAccounts),
                chips(
                  accounts.map((a) => a.account.id),
                  _draft.accountIds,
                  (id) => accounts.firstWhere((a) => a.account.id == id).account.name,
                  (s) => _draft = _draft.copyWith(accountIds: s),
                ),
              ],
              if (categories.isNotEmpty) ...[
                SectionLabel(context.l10n.filterCategories),
                chips(
                  categories.map((c) => c.id),
                  _draft.categoryIds,
                  (id) => categories.firstWhere((c) => c.id == id).name,
                  (s) => _draft = _draft.copyWith(categoryIds: s),
                ),
              ],
              if (sources.isNotEmpty) ...[
                SectionLabel(context.l10n.incomeSourcesTitle),
                chips(
                  sources.map((s) => s.id),
                  _draft.incomeSourceIds,
                  (id) => sources.firstWhere((s) => s.id == id).name,
                  (s) => _draft = _draft.copyWith(incomeSourceIds: s),
                ),
              ],
              SectionLabel(context.l10n.filterMore),
              TextField(
                controller: _counterparty,
                decoration: InputDecoration(labelText: context.l10n.filterCounterparty),
              ),
              formGap,
              TextField(
                controller: _tags,
                decoration: InputDecoration(
                  labelText: context.l10n.commonTags,
                  helperText: context.l10n.filterTagsHelp,
                ),
              ),
              formGap,
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.l10n.filterMinAmount(base.code),
                      ),
                    ),
                  ),
                  const SizedBox(width: Insets.md),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.l10n.filterMaxAmount(base.code),
                      ),
                    ),
                  ),
                ],
              ),
              if (_amountError != null)
                Padding(
                  padding: const EdgeInsets.only(top: Insets.xs),
                  child: Text(
                    _amountError!,
                    style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: Insets.xl),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: FilledButton(onPressed: () => _apply(base), child: Text(context.l10n.filterApply)),
        ),
      ],
    );
  }
}

/// Removable chips summarizing the active filter.
class ActiveFilterChips extends ConsumerWidget {
  const ActiveFilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(activeTransactionFilterProvider);
    final notifier = ref.read(activeTransactionFilterProvider.notifier);
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final sources = ref.watch(incomeSourcesByIdProvider);
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    if (f.activeCount == 0) return const SizedBox.shrink();

    String names(Set<String> ids, String Function(String) name) {
      final list = ids.map(name).toList();
      return list.length <= 2 ? list.join(', ') : '${list.take(2).join(', ')} +${list.length - 2}';
    }

    const plain = MoneyFormatter();
    final currency = base == null ? null : Currency.tryParse(base);
    String amount(int minor) => currency == null ? '$minor' : plain.formatMinor(minor, currency);

    final chips = <(String, TransactionFilter)>[
      if (f.from != null)
        (
          '${LocalDates.short(f.from!)} – ${LocalDates.short(f.to ?? f.from!)}',
          f.copyWith(from: null, to: null),
        ),
      if (f.kinds.isNotEmpty) (f.kinds.map((k) => k.label).join(', '), f.copyWith(kinds: const {})),
      if (f.accountIds.isNotEmpty)
        (
          names(f.accountIds, (id) => accounts[id]?.name ?? context.l10n.commonAccount),
          f.copyWith(accountIds: const {}),
        ),
      if (f.categoryIds.isNotEmpty)
        (
          names(f.categoryIds, (id) => categories[id]?.name ?? context.l10n.categoryFieldLabel),
          f.copyWith(categoryIds: const {}),
        ),
      if (f.incomeSourceIds.isNotEmpty)
        (
          names(f.incomeSourceIds, (id) => sources[id]?.name ?? context.l10n.commonSource),
          f.copyWith(incomeSourceIds: const {}),
        ),
      if (f.tags.isNotEmpty) ('#${f.tags.join(' #')}', f.copyWith(tags: const {})),
      if ((f.counterparty ?? '').isNotEmpty)
        ('“${f.counterparty}”', f.copyWith(counterparty: null)),
      if (f.minBaseMinor != null || f.maxBaseMinor != null)
        (
          [
            if (f.minBaseMinor != null) '≥ ${amount(f.minBaseMinor!)}',
            if (f.maxBaseMinor != null) '≤ ${amount(f.maxBaseMinor!)}',
          ].join(' y '),
          f.copyWith(minBaseMinor: null, maxBaseMinor: null),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Wrap(
        spacing: Insets.sm,
        runSpacing: Insets.sm,
        children: [
          for (final (label, without) in chips)
            InputChip(
              label: Text(label),
              onDeleted: () => notifier.set(without),
              deleteButtonTooltipMessage: context.l10n.filterRemove,
            ),
          TextButton(onPressed: notifier.clear, child: Text(context.l10n.filterRemoveAll)),
        ],
      ),
    );
  }
}
