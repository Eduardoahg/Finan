import 'dart:math' as math;

import 'image_text_reader.dart';
import 'readers/popular_reader.dart';

/// A piece of the table and the header it goes under.
typedef _Cell = ({TextLine column, TextLine line});

/// Puts back together the movement table of a bank alert read from a
/// screenshot, where a cell wraps onto two lines and the reader breaks them
/// apart.
abstract final class AlertImageText {
  static const _headers = {'monto', 'moneda', 'fecha', 'comercio', 'estatus'};
  static const _closings = ['en caso', 'si necesita', 'estamos', 'atentamente'];
  static final _amount = RegExp(r'^(?:RD|US)\s?\$\s?\d', caseSensitive: false);

  /// A date with its time, if it has one: all of it belongs to `Fecha`.
  static final _dateFirst = RegExp(
    '^\\d{1,2}/\\d{1,2}/\\d{4}(?:\\s{1,3}${PopularReader.timeSource})?',
    caseSensitive: false,
  );
  static final _statusLast = RegExp(r'^(.*\S)\s{1,3}(Aprobada|Declinada)$', caseSensitive: false);
  static final _edges = RegExp(r'^[^\p{L}]{1,8}|[^\p{L}]{1,8}$', unicode: true);

  /// The text of [lines] with the table as one `|` separated line for the
  /// headers and one per movement; the text around it keeps the reader's
  /// order. Without a table it is every line as read.
  static String compose(List<TextLine> lines) => _compose(lines) ?? _join(lines);

  static String _join(Iterable<TextLine> lines) => lines.map((l) => l.text).join('\n');

  static String? _compose(List<TextLine> lines) {
    final columns = _columnsOf(lines);
    if (columns == null) return null;
    final monto = columns.firstWhere((h) => _key(h) == 'monto');
    final height = columns.map(_height).reduce(math.max);
    // Vertical positions are doubled, so centers stay whole numbers.
    final headerEnd = _center(monto) + height;

    final under = [
      for (final line in lines)
        if (!columns.contains(line) && line.text.trim().isNotEmpty && _center(line) > headerEnd)
          line,
    ]..sort((a, b) => a.top.compareTo(b.top));

    final body = <TextLine>[];
    final cells = <_Cell>[];
    var bottom = columns.fold(0, (low, h) => math.max(low, h.bottom));
    var hasAmount = false;
    for (final line in under) {
      final text = line.text.trim().toLowerCase();
      // Until the first movement, the table may start far below its headers.
      if (_closings.any(text.startsWith) || (hasAmount && line.top - bottom > 3 * height)) break;
      // After a movement, headers side by side start another table. One
      // header word on its own is the text of a cell.
      if (hasAmount && _isHeaderRow(line, under, height)) break;
      final (cells: found, :widest) = _cellsOf(line, columns);
      // After a movement, a line across the table is the footer under it.
      if (hasAmount && widest >= 3) break;
      if (widest > 1) return null;
      body.add(line);
      cells.addAll(found);
      bottom = math.max(bottom, line.bottom);
      hasAmount = hasAmount || found.any((c) => c.column == monto && _isAmount(c.line));
    }

    final amounts = [
      for (final c in cells)
        if (c.column == monto && _isAmount(c.line)) c.line,
    ];
    if (amounts.isEmpty) return null;

    final rows = [for (final _ in amounts) <_Cell>[]];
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
      columns.map(_word).join(' | '),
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

  /// Whether [line] and another of [lines], at about its height, are headers.
  static bool _isHeaderRow(TextLine line, List<TextLine> lines, int height) {
    bool isHeader(TextLine l) => _headers.contains(_key(l));
    return isHeader(line) &&
        lines.any((o) => o != line && isHeader(o) && _apart(o, line) <= 2 * height);
  }

  /// The five header lines from left to right, taken at the height of the
  /// first `Monto` that has all the others beside it.
  static List<TextLine>? _columnsOf(List<TextLine> lines) {
    final named = [
      for (final line in lines)
        if (_headers.contains(_key(line))) line,
    ];
    for (final monto in named.where((l) => _key(l) == 'monto')) {
      final beside = <String, TextLine>{'monto': monto};
      for (final line in named) {
        if (_apart(line, monto) <= 2 * math.max(_height(monto), _height(line))) {
          beside.putIfAbsent(_key(line), () => line);
        }
      }
      if (beside.length == _headers.length) {
        return beside.values.toList()..sort((a, b) => a.left.compareTo(b.left));
      }
    }
    return null;
  }

  /// The cells of [line], split where the reader merged a date or a status
  /// with its neighbour, and how many headers its widest piece still spans.
  static ({List<_Cell> cells, int widest}) _cellsOf(TextLine line, List<TextLine> columns) {
    TextLine named(String key) => columns.firstWhere((h) => _key(h) == key);
    final cells = <_Cell>[];
    var rest = _part(line, 0, line.text.trim().length);
    TextLine? column;

    final date = _dateFirst.firstMatch(rest.text);
    final merchant = date == null ? '' : rest.text.substring(date.end);
    if (merchant.startsWith(RegExp(r'\s'))) {
      final length = rest.text.length;
      cells.add((column: named('fecha'), line: _part(rest, 0, date!.end)));
      rest = _part(rest, length - merchant.trimLeft().length, length);
      column = named('comercio');
    }
    final status = _statusLast.firstMatch(rest.text);
    if (status != null) {
      final length = rest.text.length;
      cells.add((
        column: named('estatus'),
        line: _part(rest, length - status.group(2)!.length, length),
      ));
      rest = _part(rest, 0, status.group(1)!.length);
    }
    cells.add((column: column ?? _columnOf(rest, columns), line: rest));

    var widest = 0;
    for (final cell in cells) {
      final spanned = columns.where(
        (h) => h.left + h.right >= 2 * cell.line.left && h.left + h.right <= 2 * cell.line.right,
      );
      widest = math.max(widest, spanned.length);
    }
    return (cells: cells, widest: widest);
  }

  /// Characters [from] to [to] of the trimmed text of [line], with the share
  /// of its box they are expected to take.
  static TextLine _part(TextLine line, int from, int to) {
    final text = line.text.trim();
    if (from == 0 && to == text.length) {
      return text == line.text ? line : _box(line, text, line.left, line.right);
    }
    final width = line.right - line.left;
    return _box(
      line,
      text.substring(from, to),
      line.left + width * from ~/ text.length,
      line.left + width * to ~/ text.length,
    );
  }

  static TextLine _box(TextLine line, String text, int left, int right) =>
      TextLine(text, left: left, top: line.top, right: right, bottom: line.bottom);

  /// The header that starts or is centered closest to where [line] is.
  static TextLine _columnOf(TextLine line, List<TextLine> columns) {
    int distance(TextLine h) =>
        math.min(2 * (line.left - h.left).abs(), (line.left + line.right - h.left - h.right).abs());
    return columns.reduce((best, h) => distance(h) < distance(best) ? h : best);
  }

  /// A header without the punctuation the reader picked up around it.
  static String _word(TextLine line) => line.text.replaceAll(_edges, '');

  static String _key(TextLine line) => _word(line).toLowerCase();

  static bool _isAmount(TextLine line) => _amount.hasMatch(line.text.trim());

  static int _height(TextLine line) => line.bottom - line.top;

  static int _center(TextLine line) => line.top + line.bottom;

  static int _apart(TextLine a, TextLine b) => (_center(a) - _center(b)).abs();
}
