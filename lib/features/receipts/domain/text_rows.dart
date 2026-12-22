import 'dart:math' as math;

import '../../inbox/domain/image_text_reader.dart';

/// Puts back together the rows of a document read as loose lines, so a label
/// and the amount of its row end up in the same text.
abstract final class TextRows {
  /// Rows from top to bottom, each one read from left to right. The tilt of
  /// the photo is corrected first.
  static List<String> join(List<TextLine> lines) {
    final angle = _tilt(lines) * math.pi / 180;
    final placed = [
      for (final l in lines)
        if (l.text.trim().isNotEmpty) _Placed.of(l, angle),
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

  /// Middle tilt of the lines long enough to measure it.
  static double _tilt(List<TextLine> lines) {
    final angles = [
      for (final l in lines)
        if (l.right - l.left >= 3 * (l.bottom - l.top) || l.angle.abs() > 15) l.angle,
    ]..sort();
    return angles.isEmpty ? 0 : angles[angles.length ~/ 2];
  }
}

/// A line once the photo is straightened.
class _Placed {
  const _Placed(this.text, this.x, this.y, this.height);

  factory _Placed.of(TextLine line, double angle) {
    final cx = (line.left + line.right) / 2;
    final cy = (line.top + line.bottom) / 2;
    final width = line.right - line.left;
    final height = line.bottom - line.top;
    final sin = math.sin(angle);
    final cos = math.cos(angle);
    // The box of a tilted line is taller than its letters.
    final tilt = cos * cos - sin * sin;
    final letters = tilt > 0.2
        ? (height * cos - width * sin.abs()) / tilt
        : math.min(width, height);
    return _Placed(
      line.text.trim(),
      cx * cos + cy * sin,
      cy * cos - cx * sin,
      math.max(letters, 1),
    );
  }

  final String text;
  final double x;
  final double y;
  final double height;
}

class _Row {
  _Row(_Placed first) : _parts = [first];

  final List<_Placed> _parts;

  bool accepts(_Placed line) {
    final y = _parts.fold<double>(0, (sum, p) => sum + p.y) / _parts.length;
    final height = _parts.fold<double>(line.height, (min, p) => math.min(min, p.height));
    return (line.y - y).abs() < height * 0.6;
  }

  void add(_Placed line) => _parts.add(line);

  String get text => (_parts..sort((a, b) => a.x.compareTo(b.x))).map((p) => p.text).join(' ');
}
