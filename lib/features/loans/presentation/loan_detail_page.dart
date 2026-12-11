import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

/// Loan detail. Minimal placeholder until the full detail screen lands.
class LoanDetailPage extends ConsumerWidget {
  const LoanDetailPage({super.key, required this.loanId});

  final String loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loans = ref.watch(loansProvider).value ?? const [];
    final name = loans.where((l) => l.id == loanId).map((l) => l.name).firstOrNull;
    return Scaffold(appBar: AppBar(title: Text(name ?? '')));
  }
}
