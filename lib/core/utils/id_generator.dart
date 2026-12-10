import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Generates time-ordered UUID v7 identifiers on the client.
class IdGenerator {
  IdGenerator() : _uuid = const Uuid();
  final Uuid _uuid;
  String next() => _uuid.v7();
}

final idGeneratorProvider = Provider<IdGenerator>((ref) => IdGenerator());
