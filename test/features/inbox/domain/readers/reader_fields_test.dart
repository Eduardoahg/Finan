import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/domain/readers/reader_fields.dart';
import 'package:flutter_test/flutter_test.dart';

const found = {
  'Consumo VISA *5566': '5566',
  'Compra TC*8080': '8080',
  'Cta ...1357': '1357',
  'Cta …1357': '1357',
  'tarjeta terminada 4321': '4321',
  'card ending 7788': '7788',
  'card ending in 7788': '7788',
  'aplicado a su cuenta 0099 el 30/11/2026': '0099',
  'Tarjeta 7777. 01/12/2026': '7777',
  'en tu cuenta de ahorro 9911': '9911',
  'tarjeta ****1234, terminada en 1234': '1234', // same card twice
  // The currency starts the next amount.
  r'tarjeta 1234 RD$500.00': '1234',
  r'tarjeta 1234 RD$ 500.00': '1234',
  'tarjeta 1234 DOP 500.00': '1234',
  'cuenta 1234 USD 20.00': '1234',
  'Estado de cuenta 2026. Tarjeta terminada en 1234': '1234',
  'tarjeta **** 1234': '1234',
  // A partly masked number: only its end counts.
  'tarjeta 4539 **** **** 1234': '1234',
  'tarjeta 4539********1234': '1234',
  'tarjeta 4539 12** **** 1234': '1234',
  'tarjeta de cr\u00e9dito 4539 **** **** 1234': '1234',
  '*Tarjeta ****1234*': '1234', // chat bold
  'cuenta 0099': '0099',
  'cuenta 0099.': '0099',
  '*tarjeta 5102* en': '5102',
  'cuenta 5566 12/12/2026': '5566',
  r'tarjeta 5102 RD$385.00': '5102',
  // A single separator is not a mask.
  'Tarjeta 5102 \u00b7 RD\$385.00': '5102',
  'Tarjeta 5102 \u2022 RD\$385.00': '5102',
  r'Tarjeta 5102 - RD$385.00': '5102',
  r'Tarjeta 5102 -- RD$385.00': '5102',
  // A rule on the next line is not a mask.
  'Tarjeta 5102\n--------\nMonto: RD\$50': '5102',
  'Tarjeta 5102\r\n--------\r\nMonto: RD\$50': '5102',
  'Tarjeta 5102\n____': '5102',
};
const missing = [
  'Pago 2026 recibido',
  'tarjeta 4111 1111 1111 1111',
  'cuenta 1234 5678 9012',
  'Su estado de cuenta 2026 ya está disponible',
  'estados de cuenta 2026',
  'period ending 2026-12-20',
  'Promocion terminada 2026-12-01',
  'terminada en 12/2026',
  'Cargo a su tarjeta 5000 pesos 12/12/2026',
  'Monto: *5000* en SUPERMERCADO',
  'Gracias por preferirnos... 2026',
  'Cargo a su tarjeta 5000 pesos',
  'Abono a cuenta 1500.00',
  'cuenta 1,500.00',
  'tarjeta 5000 DOP',
  r'tarjeta 5000 RD$.',
  'cuenta 0012345678',
  'De la cuenta 1111 a la cuenta 2222', // two accounts
];
const neverTheFirstDigits = [
  'tarjeta 4539 XXXX XXXX 1234',
  'tarjeta 4539-XXXX-XXXX-1234',
  'tarjeta 4539-****-****-1234',
  'tarjeta 4539 12XX XXXX 1234',
  'tarjeta 4539 1XXX XXXX 1234',
  'tarjeta 4539xxxxxxxx1234',
  'tarjeta 4539 \u2022\u2022\u2022\u2022 \u2022\u2022\u2022\u2022 1234',
  'tarjeta 4539 .... .... 1234',
  'tarjeta 4539 \u25cf\u25cf\u25cf\u25cf \u25cf\u25cf\u25cf\u25cf 1234',
  'tarjeta 4539 #### #### 1234',
  'tarjeta 4539 ---- ---- 1234',
  'tarjeta 4539 ____ ____ 1234',
  'tarjeta 4539 \u2013 **** \u2013 1234',
  'tarjeta 4539/XXXX/1234',
  'tarjeta 4539 (****) 1234',
];
const dates = {
  '21 DIC 2026.': '2026-12-21',
  '21 DIC 2026, 10:45': '2026-12-21',
  '21-DIC-2026': '2026-12-21',
  'Dec 20, 2026': '2026-12-20',
  '5 de enero de 2026': '2026-01-05',
  '3 sept 2026': '2026-09-03',
  '15-AUG-26': '2026-08-15',
};
const noDate = [
  '31-FEB-2026',
  '21 dic 10:30',
  '20 marzipan 2026',
  'Compra 21 DIC 2050.00 DOP',
  '21 DIC 2,050.00',
  'DIC 21, 2050.00',
];

void main() {
  test('last4 with a clue', () {
    for (final e in found.entries) {
      expect(ReaderFields.last4Of(e.key), e.value, reason: e.key);
    }
  });

  test('last4 without a clue or with two accounts is null', () {
    for (final text in missing) {
      expect(ReaderFields.last4Of(text), isNull, reason: text);
    }
  });

  test('two different endings are told apart from none', () {
    const card = 'tarjeta terminada en 1111';
    expect(ReaderFields.hasMixedLast4('$card, cuenta terminada en 2222'), isTrue);
    expect(ReaderFields.hasMixedLast4('$card. Su $card'), isFalse);
    expect(ReaderFields.hasMixedLast4('Retiro de RD\$500.00'), isFalse);
  });

  test('a purchase to pick up in the shop is not a withdrawal', () {
    expect(ReaderFields.kindOf('compra en línea con retiro en tienda'), AlertKind.expense);
    expect(ReaderFields.kindOf('retiro en tienda por rd\$500'), AlertKind.withdrawal);
    expect(ReaderFields.kindOf('retiro en cajero'), AlertKind.withdrawal);
  });

  test('a masked card never gives its first digits', () {
    for (final text in neverTheFirstDigits) {
      expect(ReaderFields.last4Of(text), anyOf(isNull, '1234'), reason: text);
    }
  });

  test('month names', () {
    for (final e in dates.entries) {
      expect(ReaderFields.dateOf(e.key), e.value, reason: e.key);
    }
  });

  test('not a date', () {
    for (final text in noDate) {
      expect(ReaderFields.dateOf(text), isNull, reason: text);
    }
  });
}
