import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/result/result.dart';

part 'income_source.freezed.dart';

enum IncomeSourceKind {
  salary('Salario'),
  rental('Alquiler'),
  freelance('Trabajo freelance'),
  sales('Ventas'),
  commission('Comisiones'),
  dividend('Dividendos'),
  interest('Intereses'),
  refund('Reembolsos'),
  gift('Regalos'),
  other('Otro');

  const IncomeSourceKind(this.label);
  final String label;
}

@freezed
abstract class IncomeSource with _$IncomeSource {
  const factory IncomeSource({
    required String id,
    required String name,
    required IncomeSourceKind kind,
    String? defaultPayerId,
    String? defaultPayerName,
    String? defaultAccountId,
    String? defaultCategoryId,
    String? notes,
    @Default(false) bool isArchived,
  }) = _IncomeSource;
}

abstract final class IncomeSourceValidator {
  static Map<String, String> validate(IncomeSource s) {
    final errors = <String, String>{};
    final name = s.name.trim();
    if (name.isEmpty) errors['name'] = 'Escribe un nombre';
    if (name.length > 80) errors['name'] = 'Máximo 80 caracteres';
    if ((s.defaultPayerName?.trim().length ?? 0) > 80) {
      errors['payer'] = 'Máximo 80 caracteres';
    }
    if ((s.notes?.length ?? 0) > 500) errors['notes'] = 'Máximo 500 caracteres';
    return errors;
  }
}

abstract interface class IncomeSourceRepository {
  Stream<List<IncomeSource>> watchAll({bool includeArchived = false});

  /// Creates when [source.id] is empty, otherwise updates. The payer is
  /// resolved by name from [IncomeSource.defaultPayerName].
  Future<Result<IncomeSource>> save(IncomeSource source);

  Future<Result<void>> setArchived(String id, {required bool archived});
}
