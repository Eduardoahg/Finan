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

  test('a second table ends the first', () {
    // Its headers 50 px below the first movement, its own movement below them.
    final second = [
      for (final l in [...header, ...row]) at(l.text, l.left, l.right, l.top + 100),
    ];
    expect(AlertImageText.compose([...header, ...row, ...second]), '$table\n${plain(second)}');
  });

  test('a merchant wrapping onto a header word stays in its row', () {
    final first = [
      for (final l in row)
        at(
          {'TIENDA': 'CAMARA DE', 'EJEMPLO': 'COMERCIO'}[l.text] ?? l.text,
          l.left,
          l.right,
          l.top,
        ),
    ];
    final second = [for (final l in row) at(l.text, l.left, l.right, l.top + 100)];
    expect(
      AlertImageText.compose([...header, ...first, ...second]),
      '${table.replaceFirst('TIENDA EJEMPLO', 'CAMARA DE COMERCIO')}\n'
      '${table.split('\n').last}',
    );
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

  group('a 1080 px screenshot', () {
    TextLine big(String t, int left, int right, int top) =>
        TextLine(t, left: left, right: right, top: top, bottom: top + 40);

    const words = ['Monto', 'Moneda', 'Fecha', 'Comercio', 'Estatus'];
    const spans = [(40, 160), (250, 400), (460, 580), (660, 850), (890, 1040)];
    List<TextLine> heads([String Function(String)? write]) => [
      for (var i = 0; i < words.length; i++)
        big(write?.call(words[i]) ?? words[i], spans[i].$1, spans[i].$2, 100),
    ];

    final amount = big(r'RD$450.25', 40, 230, 300);
    final currency = big('Peso', 250, 340, 300);
    final date = big('15/12/2026', 460, 640, 300);
    final shop = big('TIENDA', 660, 800, 300);
    final status = big('Aprobada', 890, 1050, 300);
    const headLine = 'Monto | Moneda | Fecha | Comercio | Estatus';

    String movement(String merchant) => 'RD\$450.25 | Peso | 15/12/2026 | $merchant | Aprobada';

    void expectRead(List<TextLine> lines, String merchant) {
      final text = AlertImageText.compose([
        big('Gracias por utilizar su VISA, terminada en 1234.', 40, 1000, 20),
        ...lines,
      ]);
      expect(text, endsWith('\n$headLine\n${movement(merchant)}'));
      expect(const PopularReader().read(text)!.merchant, merchant);
    }

    test('joins a merchant on three lines', () {
      expectRead([
        ...heads(),
        big('SUPER', 660, 790, 252),
        amount, currency, date, //
        shop,
        big('EJEMPLO', 660, 830, 348),
        status,
      ], 'SUPER TIENDA EJEMPLO');
    });

    test('accepts a large gap under the headers', () {
      expectRead([...heads(), amount, currency, date, shop, status], 'TIENDA');
    });

    for (final mark in [':', '.', ' |']) {
      test('reads headers ending in "$mark"', () {
        expectRead([...heads((w) => '$w$mark'), amount, currency, date, shop, status], 'TIENDA');
      });
    }

    for (var i = 0; i < words.length; i++) {
      test('is plain text without the ${words[i]} header', () {
        final lines = [...heads()..removeAt(i), amount, currency, date, shop, status];
        expect(AlertImageText.compose(lines), plain(lines));
      });
    }

    test('splits a date merged with the merchant', () {
      expectRead([
        ...heads(),
        amount, currency, //
        big('15/12/2026 TIENDA', 460, 800, 300),
        status,
      ], 'TIENDA');
    });

    test('splits a status merged with the merchant', () {
      expectRead([
        ...heads(),
        amount, currency, date, //
        big('TIENDA Aprobada', 660, 1050, 300),
      ], 'TIENDA');
    });

    test('is plain text when a line covers two columns', () {
      final lines = [...heads(), amount, big('Peso 15/12', 250, 580, 300), shop, status];
      expect(AlertImageText.compose(lines), plain(lines));
    });

    test('takes the tallest header as the line height', () {
      final tall = heads();
      tall[3] = const TextLine('Comercio', left: 660, top: 100, right: 850, bottom: 160);
      final lines = [
        ...tall,
        amount,
        currency,
        date,
        shop,
        status,
        big('EJEMPLO', 660, 830, 510 - 40),
      ];
      expect(AlertImageText.compose(lines), '$headLine\n${movement('TIENDA EJEMPLO')}');
    });

    const footer = 'Banco Demo, todos los derechos reservados';

    test('ends the table at a footer across three columns', () {
      final text = AlertImageText.compose([
        ...heads(), amount, currency, date, shop, status, //
        big(footer, 40, 800, 360),
        big('Santo Domingo', 40, 300, 420),
      ]);
      expect(text, '$headLine\n${movement('TIENDA')}\n$footer\nSanto Domingo');
    });

    test('is plain text for a footer across two columns', () {
      final lines = [
        ...heads(), amount, currency, date, shop, status, //
        big(footer, 40, 400, 360),
      ];
      expect(AlertImageText.compose(lines), plain(lines));
    });

    test('is plain text for a wide line before the first amount', () {
      final lines = [...heads(), big(footer, 40, 800, 200), amount, currency, date, shop, status];
      expect(AlertImageText.compose(lines), plain(lines));
    });

    test('splits a line merged across three columns', () {
      expectRead([
        ...heads(), amount, currency, //
        big('15/12/2026 TIENDA Aprobada', 460, 1050, 305),
      ], 'TIENDA');
    });

    for (final time in ['10:45', '10:45 AM', '10:45:30 p. m.']) {
      test('keeps the time "$time" with its date', () {
        final lines = [
          ...heads(), amount, currency, //
          big('15/12/2026 $time', 460, 640, 300), shop, status,
        ];
        final text = AlertImageText.compose(lines);
        expect(text, '$headLine\nRD\$450.25 | Peso | 15/12/2026 $time | TIENDA | Aprobada');
      });
    }

    for (final time in ['10:45', '10:45 AM']) {
      test('splits the merchant after "$time"', () {
        final text = AlertImageText.compose([
          big('Gracias por utilizar su VISA, terminada en 1234.', 40, 1000, 20),
          ...heads(), amount, currency, //
          big('15/12/2026 $time TIENDA', 460, 820, 300), status,
        ]);
        expect(text, contains('| 15/12/2026 $time | TIENDA |'));
        expect(const PopularReader().read(text)!.merchant, 'TIENDA');
      });
    }
  });
}
