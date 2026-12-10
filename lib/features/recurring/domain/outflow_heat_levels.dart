/// Intensity levels of the outflow calendar.
abstract final class OutflowHeatLevels {
  static const levelCount = 4;

  /// Level 0 for no outflow, otherwise 1..4 by quartile of the non-zero
  /// [values] (the day amounts in the visible window).
  static int levelOf(int value, List<int> values) {
    if (value <= 0) return 0;
    final sorted = [
      for (final v in values)
        if (v > 0) v,
    ]..sort();
    if (sorted.isEmpty) return 0;
    for (var level = 1; level < levelCount; level++) {
      final cut = sorted[(sorted.length * level ~/ levelCount).clamp(0, sorted.length - 1)];
      if (value < cut) return level;
    }
    return levelCount;
  }
}
