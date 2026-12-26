import 'dart:math' as math;

import 'image_text_reader.dart';

/// Puts back together the movement table of a bank alert read from a
/// screenshot, where a cell wraps onto two lines and the reader breaks them
/// apart.
abstract final class AlertImageText {
  static const _headers = {'monto', 'moneda', 'fecha', 'comercio', 'estatus'};
  static const _required = ['monto', 'fecha', 'comercio'];
  static const _closings = ['en caso', 'si necesita', 'estamos', 'atentamente'];
  static final _amount = RegExp(r'^(?:RD|US)\s?\$\s?\d', caseSensitive: false);

  /// The text of [lines] with the table as one `|` separated line for the
  /// headers and one per movement; the text around it keeps the reader's
  /// order. Without a table it is every line as read.
  static String compose(List<TextLine> lines) => _compose(lines) ?? _join(lines);

  static String _join(Iterable<TextLine> lines) => lines.map((l) => l.text).join('\n');

  static String? _compose(List<TextLine> lines) {
    final columns = _columnsOf(lines);
    if (columns == null) return null;
    final monto = columns.firstWhere((h) => _key(h) == 'monto');
    final height = monto.bottom - monto.top;
    // Vertical positions are doubled, so centers stay whole numbers.
    final headerEnd = _center(monto) + height;

    final under = [
      for (final line in lines)
        if (!columns.contains(line) && line.text.trim().isNotEmpty && _center(line) > headerEnd)
          line,
    ]..sort((a, b) => a.top.compareTo(b.top));

    final body = <TextLine>[];
    var bottom = columns.fold(0, (low, h) => math.max(low, h.bottom));
    for (final line in under) {
      final text = line.text.trim().toLowerCase();
      if (_closings.any(text.startsWith) || line.top - bottom > 3 * height) break;
      body.add(line);
      bottom = math.max(bottom, line.bottom);
    }

    final cells = [for (final line in body) (column: _columnOf(line, columns), line: line)];
    final amounts = [
      for (final c in cells)
        if (c.column == monto && _amount.hasMatch(c.line.text.trim())) c.line,
    ];
    if (amounts.isEmpty) return null;

    final rows = [for (final _ in amounts) <({TextLine column, TextLine line})>[]];
    for (final cell in cells) {
      var row = amounts.indexOf(cell.line);
      if (row < 0) {
        row = 0;
        for (var i = 1; i < amounts.length; i++) {
          if (_apart(cell.line, amounts[i]) < _apart(cell.line, amounts[row])) row = i;
        }
      }
      rows[row].add(cell);
    }

    final above = <TextLine>[];
    final below = <TextLine>[];
    for (final line in lines) {
      if (columns.contains(line) || body.contains(line)) continue;
      (_center(line) > headerEnd ? below : above).add(line);
    }

    return [
      if (above.isNotEmpty) _join(above),
      columns.map((h) => h.text.trim()).join(' | '),
      for (final row in rows)
        columns
            .map(
              (h) => [
                for (final c in row)
                  if (c.column == h) c.line.text.trim(),
              ].join(' '),
            )
            .join(' | '),
      if (below.isNotEmpty) _join(below),
    ].join('\n');
  }

  /// The header lines from left to right, taken at the height of the first
  /// `Monto` that has the required ones beside it.
  static List<TextLine>? _columnsOf(List<TextLine> lines) {
    final named = [
      for (final line in lines)
        if (_headers.contains(_key(line))) line,
    ];
    for (final monto in named.where((l) => _key(l) == 'monto')) {
      final beside = <String, TextLine>{'monto': monto};
      for (final line in named) {
        if (_apart(line, monto) <= 2 * (monto.bottom - monto.top)) {
          beside.putIfAbsent(_key(line), () => line);
        }
      }
      if (_required.every(beside.containsKey)) {
        return beside.values.toList()..sort((a, b) => a.left.compareTo(b.left));
      }
    }
    return null;
  }

  /// The header that starts or is centered closest to where [line] is.
  static TextLine _columnOf(TextLine line, List<TextLine> columns) {
    int distance(TextLine h) =>
        math.min(2 * (line.left - h.left).abs(), (line.left + line.right - h.left - h.right).abs());
    return columns.reduce((best, h) => distance(h) < distance(best) ? h : best);
  }

  static String _key(TextLine line) => line.text.trim().toLowerCase();

  static int _center(TextLine line) => line.top + line.bottom;

  static int _apart(TextLine a, TextLine b) => (_center(a) - _center(b)).abs();
}
