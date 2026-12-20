import 'lock_record.dart';

abstract interface class PinHasher {
  Future<PinHash> hash(String pin);

  /// Uses the cost stored in [expected].
  Future<bool> verify(String pin, PinHash expected);
}
