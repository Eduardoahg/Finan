import 'package:finan_app/features/inbox/domain/alert_image_text.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:finan_app/features/inbox/domain/readers/popular_reader.dart';
import 'package:flutter_test/flutter_test.dart';

TextLine at(String t, int left, int right, int top) =>
    TextLine(t, left: left, right: right, top: top, bottom: top + 20);

final header = [
  at('Monto', 20, 80, 100), at('Moneda', 130, 200, 100), at('Fecha', 250, 310, 100), //
  at('Comercio', 370, 460, 100), at('Estatus', 520, 590, 100),
];
final row = [
  at(r'RD$450.25', 20, 110, 150), at('Peso', 130, 175, 138), at('dominicano', 130, 225, 162), //
  at('15/12/2026', 250, 350, 150), at('TIENDA', 370, 440, 138), at('EJEMPLO', 370, 455, 162),
  at('Aprobada', 520, 600, 150),
];
const table =
    'Monto | Moneda | Fecha | Comercio | Estatus\n'
    r'RD$450.25 | Peso dominicano | 15/12/2026 | TIENDA EJEMPLO | Aprobada';

String plain(List<TextLine> lines) => lines.map((l) => l.text).join('\n');

void main() {
  test('joins cells split over two lines', () {
    expect(AlertImageText.compose([...header, ...row]), table);
  });

  test('the order of the reader does not matter', () {
    final byColumn = [...header, ...row]..sort((a, b) => a.left.compareTo(b.left));
    expect(AlertImageText.compose(byColumn), table);
  });

  test('second line below the row', () {
    final lines = [
      ...header,
      at(r'RD$450.25', 20, 110, 150), at('Peso', 130, 175, 150), //
      at('dominicano', 130, 225, 174), at('15/12/2026', 250, 350, 150),
      at('TIENDA', 370, 440, 150), at('EJEMPLO', 370, 455, 174), at('Aprobada', 520, 600, 150),
    ];
    expect(AlertImageText.compose(lines), table);
  });

  test('two movements stay in two rows', () {
    // The same row, 100 px lower, with its own values.
    const values = {
      r'RD$450.25': r'US$12.00',
      'Peso': 'Dólar',
      'dominicano': 'americano',
      '15/12/2026': '16/12/2026',
      'TIENDA': 'CAFE',
      'EJEMPLO': 'DEMO',
    };
    final second = [
      for (final l in row) at(values[l.text] ?? l.text, l.left, l.right, l.top + 100),
    ];
    expect(
      AlertImageText.compose([...header, ...row, ...second]),
      '$table\n'
      r'US$12.00 | Dólar americano | 16/12/2026 | CAFE DEMO | Aprobada',
    );
  });

  test('an empty cell stays empty', () {
    final lines = [...header, ...row.where((l) => l.left != 370)];
    expect(
      AlertImageText.compose(lines),
      'Monto | Moneda | Fecha | Comercio | Estatus\n'
      r'RD$450.25 | Peso dominicano | 15/12/2026 |  | Aprobada',
    );
  });

  test('text around the table is kept', () {
    const above = 'Gracias por utilizar su VISA, terminada en 1234.';
    const below = 'En caso de requerir mayor información';
    final text = AlertImageText.compose([
      at(above, 20, 500, 40),
      ...header,
      ...row,
      at(below, 20, 400, 200),
    ]);
    expect(text, '$above\n$table\n$below');

    final alert = const PopularReader().read(text)!;
    expect(alert.amountMinor, 45025);
    expect(alert.currencyCode, 'DOP');
    expect(alert.occurredOn, '2026-12-15');
    expect(alert.last4, '1234');
    expect(alert.merchant, 'TIENDA EJEMPLO');
  });

  test('a large gap ends the table', () {
    final footer = at('Banco Demo', 20, 200, 300);
    expect(AlertImageText.compose([...header, ...row, footer]), '$table\nBanco Demo');
  });

  group('no table', () {
    final cases = {
      'no headers': row,
      'headers merged in one line': [
        at('Monto Moneda Fecha Comercio Estatus', 20, 590, 100),
        ...row,
      ],
      'headers at different heights': [header[0], header[2], at('Comercio', 370, 460, 400), ...row],
      'no amount under Monto': [...header, ...row.skip(1)],
    };
    for (final e in cases.entries) {
      test(e.key, () => expect(AlertImageText.compose(e.value), plain(e.value)));
    }
  });
}
