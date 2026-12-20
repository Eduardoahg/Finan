/// Why a PIN cannot be used.
enum PinProblem { length, repeated, sequence }

/// Rules for a new PIN.
abstract final class PinPolicy {
  static const int length = 6;

  /// Null when [pin] is fine.
  static PinProblem? check(String pin) {
    if (!RegExp('^[0-9]{$length}\$').hasMatch(pin)) return PinProblem.length;
    final steps = {for (var i = 1; i < length; i++) pin.codeUnitAt(i) - pin.codeUnitAt(i - 1)};
    if (steps.length > 1) return null;
    return switch (steps.single) {
      0 => PinProblem.repeated,
      1 || -1 => PinProblem.sequence,
      _ => null,
    };
  }
}
