import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../domain/income_source.dart';
import '../providers.dart';

IconData incomeSourceIcon(IncomeSourceKind kind) => switch (kind) {
  IncomeSourceKind.salary => Icons.work_outline,
  IncomeSourceKind.rental => Icons.home_outlined,
  IncomeSourceKind.freelance => Icons.laptop_outlined,
  IncomeSourceKind.sales => Icons.storefront_outlined,
  IncomeSourceKind.commission => Icons.percent,
  IncomeSourceKind.dividend => Icons.trending_up,
  IncomeSourceKind.interest => Icons.savings_outlined,
  IncomeSourceKind.refund => Icons.replay,
  IncomeSourceKind.gift => Icons.card_giftcard_outlined,
  IncomeSourceKind.other => Icons.more_horiz,
};

class IncomeSourcesPage extends ConsumerStatefulWidget {
  const IncomeSourcesPage({super.key});

  @override
  ConsumerState<IncomeSourcesPage> createState() => _IncomeSourcesPageState();
}

class _IncomeSourcesPageState extends ConsumerState<IncomeSourcesPage> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final sources = ref.watch(incomeSourcesProvider(includeArchived: _showArchived));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fuentes de ingreso'),
        actions: [
          IconButton(
            tooltip: _showArchived ? 'Ocultar archivadas' : 'Mostrar archivadas',
            icon: Icon(_showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined),
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newIncomeSource),
        icon: const Icon(Icons.add),
        label: const Text('Fuente'),
      ),
      body: sources.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('No se pudieron cargar las fuentes')),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.south_west,
                title: 'Configura de dónde viene tu dinero',
                message:
                    'Salario, alquiler de un apartamento, trabajos puntuales, ventas, comisiones… '
                    'Cada fuente puede tener su pagador y cuenta por defecto.',
                actionLabel: 'Agregar fuente',
                onAction: () => context.push(Routes.newIncomeSource),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
                children: [
                  ConstrainedContent(
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < list.length; i++) ...[
                            if (i > 0) const Divider(indent: 72),
                            ListTile(
                              leading: TokenAvatar(
                                icon: incomeSourceIcon(list[i].kind),
                                color: colors.income,
                              ),
                              title: Text(list[i].name),
                              subtitle: Text(
                                [
                                  list[i].kind.label,
                                  if (list[i].defaultPayerName != null) list[i].defaultPayerName!,
                                  if (list[i].isArchived) 'Archivada',
                                ].join(' · '),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(Routes.editIncomeSource(list[i].id)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
