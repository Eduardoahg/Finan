import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/features/receipts/domain/receipt_data.dart';
import 'package:finan_app/features/receipts/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

ReceiptData parse(List<String> rows, {String account = 'DOP', String base = 'DOP'}) =>
    ReceiptParser.parse(
      rows,
      accountCurrency: Currency.of(account),
      baseCurrency: base,
      today: DateTime(2026, 12, 22),
    );

int? amount(List<String> rows, {String account = 'DOP'}) =>
    parse(rows, account: account).amountMinor;
String? date(List<String> rows) => parse(rows).occurredOn;
String? merchant(List<String> rows) => parse(rows).merchant;

void main() {
  // Invented receipt.
  const receipt = [
    'SUPERMERCADO EJEMPLO',
    'RNC 1-01-00000-1',
    'Av. Principal 123',
    'FACTURA DE CONSUMO',
    'NCF: B0200001234',
    'Válida hasta 31/12/2027',
    'Fecha: 21/12/2026 14:35',
    'DESCRIPCION ITBIS VALOR',
    'ARROZ 10 LB 68.64 450.00',
    'ACEITE 1 GL 122.04 609.32',
    'SUBTOTAL 1,059.32',
    'ITBIS 18% 190.68',
    'TOTAL RD\$ 1,250.00',
    'EFECTIVO 2,000.00',
    'CAMBIO 750.00',
    'TOTAL ARTICULOS: 2',
    'GRACIAS POR SU COMPRA',
  ];

  test('reads total, date and merchant of a whole receipt', () {
    final r = parse(receipt);
    expect(r.amountMinor, 125000);
    expect(r.occurredOn, '2026-12-21');
    expect(r.merchant, 'Supermercado Ejemplo');
    expect(r.otherCurrencyCode, isNull);
  });

  group('amount', () {
    test('formats', () {
      expect(amount(['TOTAL 1,250.00']), 125000);
      expect(amount(['TOTAL 1.250,00']), 125000);
      expect(amount(['Total: \$1250.00']), 125000);
      expect(amount(['TOTAL RD\$1,250']), 125000);
      expect(amount(['TOTAL RDS 1,250.00']), 125000);
      expect(amount(['TOTAL DOP 1250']), 125000);
      expect(amount(['TOTAL ........ 1,250.00']), 125000);
      expect(amount(['TOTAL 1, 250.00']), 125000);
      // As the Windows reader answers.
      expect(amount([r'TOTAL RD$ 1 ,250.oo']), 125000);
      expect(amount([r'TOTAL RD$ 1,250. 00']), 125000);
      expect(amount(['TOTAL (ITBIS INCLUIDO) 1,250.00']), 125000);
    });

    test('the value column wins over the tax column', () {
      expect(amount(['TOTAL 190.68 1,250.00']), 125000);
    });

    test('the total to pay wins over the plain total', () {
      expect(
        amount(['TOTAL 1,000.00', 'PROPINA LEGAL 10% 100.00', 'TOTAL A PAGAR 1,100.00']),
        110000,
      );
      expect(amount(['TOTAL GENERAL 1,100.00', 'TOTAL 1,000.00']), 110000);
    });

    test('a label alone takes the amount right below', () {
      expect(amount(['TOTAL', 'RD\$ 1,250.00']), 125000);
      expect(amount(['TOTAL', 'ARROZ 450.00']), isNull);
    });

    test('the same total twice is one', () {
      expect(amount(['TOTAL 1,250.00', 'TOTAL TARJETA 1,250.00']), 125000);
    });

    test('never subtotal, taxes, cash, change or item count', () {
      for (final row in [
        'SUBTOTAL 1,059.32',
        'SUB TOTAL 1,059.32',
        'SUB-TOTAL 1,059.32',
        'TOTAL ITBIS 190.68',
        'TOTAL DESCUENTO 50.00',
        'TOTAL EFECTIVO 2,000.00',
        'EFECTIVO 2,000.00',
        'CAMBIO 750.00',
        'TOTAL ARTICULOS 3',
        'CANT PRECIO TOTAL 5.00',
        'ARROZ 450.00',
      ]) {
        expect(amount([row]), isNull, reason: row);
      }
    });

    test('in doubt there is no amount', () {
      for (final rows in [
        ['TOTAL 1,000.00', 'TOTAL 1,250.00'],
        ['TOTAL 1, 259. ae'],
        ['TOTAL 1,25O.00'],
        ['TOTAL 1,e59.32'],
        ['TOTAL 1,2oo.00'],
        [r'TOTAL RD$ 1,256. ee'],
        ['TOTAL 19@.68'],
        ['TOTAL 1 250.00'],
        ['TOTAL -1,250.00'],
        ['TOTAL - 1,250.00'],
        ['TOTAL 18.00%'],
        ['TOTAL 0.00'],
        ['TOTAL 1250'],
        ['TOTAL 1,000.00', 'TOTAL A PAGAR 1,1ae.00'],
        ['TOTAL 99,999,999,999,999,999,999.00'],
      ]) {
        expect(amount(rows), isNull, reason: '$rows');
      }
    });

    test('a total in another currency is reported, not filled', () {
      final usd = parse(['TOTAL US\$ 20.80']);
      expect(usd.amountMinor, isNull);
      expect(usd.otherCurrencyCode, 'USD');
      expect(amount(['TOTAL US\$ 20.80'], account: 'USD'), 2080);

      final dop = parse(['TOTAL 1,250.00'], account: 'USD');
      expect(dop.amountMinor, isNull);
      expect(dop.otherCurrencyCode, 'DOP');
    });

    test('with two currencies it takes the one of the account', () {
      const rows = ['TOTAL RD\$ 1,250.00', 'TOTAL US\$ 20.80'];
      expect(amount(rows), 125000);
      expect(amount(rows, account: 'USD'), 2080);
    });

    test('currencies without cents', () {
      final r = ReceiptParser.parse(
        ['TOTAL JPY 1,250'],
        accountCurrency: Currency.of('JPY'),
        baseCurrency: 'DOP',
        today: DateTime(2026, 12, 22),
      );
      expect(r.amountMinor, 1250);
    });
  });

  group('date', () {
    test('formats', () {
      expect(date(['21/12/2026']), '2026-12-21');
      expect(date(['21-12-26 14:35']), '2026-12-21');
      expect(date(['21.12.2026']), '2026-12-21');
      expect(date(['2026-12-21']), '2026-12-21');
      expect(date(['12/21/2026']), '2026-12-21');
      expect(date(['21 DIC 2026']), '2026-12-21');
      expect(date(['21-dic-26']), '2026-12-21');
      expect(date(['21 de diciembre de 2026']), '2026-12-21');
    });

    test('the labelled date wins', () {
      expect(date(['Ref 01/02/2026', 'FECHA 21/12/2026']), '2026-12-21');
    });

    test('expiry, future and impossible dates are ignored', () {
      expect(date(['Vence: 01/12/2026']), isNull);
      expect(date(['Fecha de vencimiento 01/12/2026']), isNull);
      expect(date(['Fecha 21/12/2026 Vence 31/12/2027']), '2026-12-21');
      expect(date(['Fecha: 23/12/2026']), isNull);
      expect(date(['31/02/2026']), isNull);
      expect(date(['RNC 1-01-00000-1', 'Tel 809-555-0101']), isNull);
    });
  });

  group('merchant', () {
    test('skips what is not a name', () {
      expect(
        merchant(['FACTURA', 'RNC: 101000001', 'www.ejemplo.do', '****', 'La Tienda de Ana']),
        'La Tienda de Ana',
      );
    });

    test('is only looked for in the header', () {
      expect(merchant(['21/12/2026', 'ARROZ BLANCO']), isNull);
      expect(merchant(['TOTAL 5.00', 'PAN SOBAO']), isNull);
    });

    test('capitals become a readable name', () {
      expect(merchant(['FARMACIA  LA UNIÓN, SRL']), 'Farmacia La Unión, SRL');
    });

    test('is cut to 80 characters', () {
      expect(merchant(['Tienda ${'a' * 100}'])!.length, 80);
    });
  });

  group('labels read with mistakes', () {
    test('a subtotal is never the total', () {
      for (final label in ['SUB T0TAL', 'SUB-TOTA1', '5UB TOTAL', 'SU8 TOTAL', 'SUB: TOTAL']) {
        expect(amount(['$label 1,059.32']), isNull, reason: label);
      }
    });

    test('the tax and a short "descuento" are never the total', () {
      for (final label in [
        'TOTAL 1TBIS',
        'TOTAL ITB1S',
        'TOTAL lT8IS',
        'TOTAL DCTO.',
        'TOTAL DTO',
      ]) {
        expect(amount(['$label 190.68']), isNull, reason: label);
      }
    });
  });

  test('a thousand separated by a space is a doubt also after another amount', () {
    expect(amount(['TOTAL 225.00 1 475.00']), isNull);
    expect(amount(['TOTAL 100.00 18.00 118.00']), 11800);
  });

  test('a refund, with the minus at the end, is not an expense', () {
    expect(amount(['TOTAL 1,250.00-']), isNull);
  });

  test('empty, noisy and huge inputs end quickly with nothing', () {
    expect(parse(const []).isEmpty, isTrue);
    expect(parse(['###', '....', '1234567890']).isEmpty, isTrue);
    final watch = Stopwatch()..start();
    parse(List.filled(20000, 'TOTAL ${'1,111' * 2000}'));
    expect(watch.elapsedMilliseconds, lessThan(2000));
  });
}
