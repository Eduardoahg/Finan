import 'package:freezed_annotation/freezed_annotation.dart';

part 'counterparty.freezed.dart';

enum CounterpartyType { merchant, payer, person, institution }

@freezed
abstract class Counterparty with _$Counterparty {
  const factory Counterparty({
    required String id,
    required String name,
    required CounterpartyType type,
  }) = _Counterparty;
}

abstract interface class CounterpartyRepository {
  Stream<List<Counterparty>> watchAll({CounterpartyType? type});

  /// Returns the id of an existing counterparty with the same name
  /// (case-insensitive) and type, creating it when missing.
  /// Must run inside the caller's DB transaction when used during a save.
  Future<String> findOrCreate(String name, CounterpartyType type);
}
