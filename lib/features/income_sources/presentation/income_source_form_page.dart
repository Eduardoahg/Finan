import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../domain/income_source.dart';
import '../providers.dart';

class IncomeSourceFormPage extends ConsumerWidget {
  const IncomeSourceFormPage({super.key, this.sourceId});

  final String? sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = sourceId;
    if (id == null) return const _IncomeSourceForm(initial: null);
    final sources = ref.watch(incomeSourcesProvider(includeArchived: true));
    return sources.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const Scaffold(body: Center(child: Text('No se pudo cargar la fuente'))),
      data: (list) {
        final source = list.where((s) => s.id == id).firstOrNull;
        return source == null
            ? const Scaffold(body: Center(child: Text('La fuente no existe')))
            : _IncomeSourceForm(initial: source);
      },
    );
  }
}

class _IncomeSourceForm extends ConsumerStatefulWidget {
  const _IncomeSourceForm({required this.initial});
  final IncomeSource? initial;

  @override
  ConsumerState<_IncomeSourceForm> createState() => _IncomeSourceFormState();
}

class _IncomeSourceFormState extends ConsumerState<_IncomeSourceForm> {
  late final TextEditingController _name = TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _payer = TextEditingController(
    text: widget.initial?.defaultPayerName ?? '',
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.initial?.notes ?? '',
  );
  late IncomeSourceKind _kind = widget.initial?.kind ?? IncomeSourceKind.salary;
  late String? _accountId = widget.initial?.defaultAccountId;
  late String? _categoryId = widget.initial?.defaultCategoryId;
  Map<String, String> _errors = const {};

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _payer.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save({bool? archive}) async {
    final base = widget.initial;
    final source = IncomeSource(
      id: base?.id ?? '',
      name: _name.text,
      kind: _kind,
      defaultPayerName: _payer.text,
      defaultAccountId: _accountId,
      defaultCategoryId: _categoryId,
      notes: _notes.text,
      isArchived: archive ?? base?.isArchived ?? false,
    );
    final result = await ref.read(incomeSourceRepositoryProvider).save(source);
    if (!mounted) return;
    switch (result) {
      case Ok():
        context.pop();
        showMessage(
          context,
          archive == null
              ? 'Fuente guardada'
              : (archive ? 'Fuente archivada' : 'Fuente restaurada'),
        );
      case Err(:final failure):
        setState(() => _errors = handleFailure(context, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider()).value ?? const [];
    final categories =
        ref.watch(categoriesProvider(kind: CategoryKind.income)).value ?? const <Category>[];
    final byId = {for (final c in categories) c.id: c};

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Editar fuente' : 'Nueva fuente de ingreso'),
        actions: [
          if (_isEdit)
            TextButton(
              onPressed: () => _save(archive: !widget.initial!.isArchived),
              child: Text(widget.initial!.isArchived ? 'Restaurar' : 'Archivar'),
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
                TextField(
                  controller: _name,
                  autofocus: !_isEdit,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej. Alquiler apartamento Naco',
                    errorText: _errors['name'],
                    counterText: '',
                  ),
                ),
                formGap,
                DropdownButtonFormField<IncomeSourceKind>(
                  isExpanded: true,
                  initialValue: _kind,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    for (final k in IncomeSourceKind.values)
                      DropdownMenuItem(value: k, child: Text(k.label)),
                  ],
                  onChanged: (k) => setState(() => _kind = k ?? _kind),
                ),
                formGap,
                TextField(
                  controller: _payer,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Pagador u origen (opcional)',
                    hintText: 'Ej. Empresa, inquilino, cliente',
                    errorText: _errors['payer'],
                    counterText: '',
                  ),
                ),
                formGap,
                DropdownButtonFormField<String?>(
                  initialValue: accounts.any((a) => a.account.id == _accountId) ? _accountId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Cuenta donde suele entrar (opcional)',
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Ninguna')),
                    for (final a in accounts)
                      DropdownMenuItem(
                        value: a.account.id,
                        child: Text('${a.account.name} · ${a.account.currencyCode}'),
                      ),
                  ],
                  onChanged: (id) => setState(() => _accountId = id),
                ),
                formGap,
                DropdownButtonFormField<String?>(
                  initialValue: byId.containsKey(_categoryId) ? _categoryId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Categoría por defecto (opcional)'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Ninguna')),
                    for (final c in categories)
                      DropdownMenuItem(value: c.id, child: Text(categoryPath(c, byId))),
                  ],
                  onChanged: (id) => setState(() => _categoryId = id),
                ),
                formGap,
                TextField(
                  controller: _notes,
                  maxLength: 500,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Notas (opcional)',
                    errorText: _errors['notes'],
                  ),
                ),
                const SizedBox(height: Insets.xl),
                FilledButton(
                  onPressed: _save,
                  child: Text(_isEdit ? 'Guardar cambios' : 'Crear fuente'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
