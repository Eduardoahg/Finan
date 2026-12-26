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
const dates = {
  '21-DIC-2026': '2026-12-21',
  'Dec 20, 2026': '2026-12-20',
  '5 de enero de 2026': '2026-01-05',
  '3 sept 2026': '2026-09-03',
  '15-AUG-26': '2026-08-15',
};
const noDate = ['31-FEB-2026', '21 dic 10:30', '20 marzipan 2026'];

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
