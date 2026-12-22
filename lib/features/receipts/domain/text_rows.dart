import 'dart:math' as math;

import '../../inbox/domain/image_text_reader.dart';

/// Puts back together the rows of a document read as loose lines, so a label
/// and the amount of its row end up in the same text.
abstract final class TextRows {
  /// Rows from top to bottom, each one read from left to right. The tilt of
  /// the photo is corrected first.
  static List<String> join(List<TextLine> lines) {
    final slope = _slopeOf(lines);
    final placed = [
      for (final l in lines)
        if (l.text.trim().isNotEmpty) _Placed.of(l, slope),
    ]..sort((a, b) => a.y.compareTo(b.y));

    final rows = <_Row>[];
    for (final line in placed) {
      final row = rows.lastOrNull;
      if (row != null && row.accepts(line)) {
        row.add(line);
      } else {
        rows.add(_Row(line));
      }
    }
    return [for (final row in rows) row.text];
  }

  /// Middle slope of the lines long enough to measure it.
  static int _slopeOf(List<TextLine> lines) {
    final slopes = [
      for (final l in lines)
        if (l.right - l.left >= 3 * (l.bottom - l.top)) l.slope,
    ]..sort();
    return slopes.isEmpty ? 0 : slopes[slopes.length ~/ 2];
  }
}

/// A line once the photo is straightened. Heights are in thousandths of a
/// pixel, so everything stays in whole numbers.
class _Placed {
  const _Placed(this.text, this.x, this.y, this.height);

  factory _Placed.of(TextLine line, int slope) {
    final x = (line.left + line.right) ~/ 2;
    // The box of a tilted line is taller than its letters.
    final height = 1000 * (line.bottom - line.top) - (line.right - line.left) * slope.abs();
    return _Placed(
      line.text.trim(),
      x,
      500 * (line.top + line.bottom) - x * slope,
      math.max(height, 1000),
    );
  }

  final String text;
  final int x;
  final int y;
  final int height;
}

class _Row {
  _Row(_Placed first) : _parts = [first];

  final List<_Placed> _parts;

  bool accepts(_Placed line) {
    final y = _parts.fold(0, (sum, p) => sum + p.y) ~/ _parts.length;
    final height = _parts.fold(line.height, (min, p) => math.min(min, p.height));
    return (line.y - y).abs() * 10 < height * 6;
  }

  void add(_Placed line) => _parts.add(line);

  String get text => (_parts..sort((a, b) => a.x.compareTo(b.x))).map((p) => p.text).join(' ');
}
