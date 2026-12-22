import 'dart:math' as math;

import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:finan_app/features/receipts/domain/text_rows.dart';
import 'package:flutter_test/flutter_test.dart';

TextLine line(String text, int left, int top, {int width = 200, int height = 20}) =>
    TextLine(text, left: left, top: top, right: left + width, bottom: top + height);

/// The box and tilt a reader reports for [l] in a photo turned [degrees].
TextLine tilted(TextLine l, double degrees) {
  final a = degrees * math.pi / 180;
  final xs = <double>[];
  final ys = <double>[];
  for (final (x, y) in [
    (l.left, l.top),
    (l.right, l.top),
    (l.left, l.bottom),
    (l.right, l.bottom),
  ]) {
    xs.add(x * math.cos(a) - y * math.sin(a));
    ys.add(x * math.sin(a) + y * math.cos(a));
  }
  return TextLine(
    l.text,
    left: xs.reduce(math.min).round(),
    top: ys.reduce(math.min).round(),
    right: xs.reduce(math.max).round(),
    bottom: ys.reduce(math.max).round(),
    slope: (math.tan(a) * 1000).round(),
  );
}

void main() {
  // Labels first and amounts after, as the Windows reader answers.
  final columns = [
    line('SUBTOTAL', 40, 689),
    line('ITBIS 18%', 40, 759),
    line('TOTAL RD\$', 39, 829),
    line('1,059.32', 708, 689, height: 25),
    line('190.68', 741, 759),
    line('1,250.00', 706, 829),
  ];
  const rows = ['SUBTOTAL 1,059.32', 'ITBIS 18% 190.68', 'TOTAL RD\$ 1,250.00'];

  test('joins a label with the amount of its row', () {
    expect(TextRows.join(columns), rows);
  });

  test('a tilted photo gives the same rows', () {
    for (final degrees in [-6.0, -2.0, 2.0, 6.0]) {
      expect(
        TextRows.join([for (final l in columns) tilted(l, degrees)]),
        rows,
        reason: '$degrees',
      );
    }
  });

  test('tight rows stay apart and blank lines are dropped', () {
    expect(
      TextRows.join([line('A', 0, 0), line('B', 0, 22), line('  ', 300, 0), line('1', 300, 23)]),
      ['A', 'B 1'],
    );
    expect(TextRows.join(const []), isEmpty);
  });
}
