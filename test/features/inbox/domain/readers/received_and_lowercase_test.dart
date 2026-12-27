import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/domain/readers/alert_reader.dart';
import 'package:finan_app/features/inbox/domain/readers/general_reader.dart';
import 'package:flutter_test/flutter_test.dart';

ReadAlert _read(String text) =>
    GeneralReader(baseCurrency: 'DOP').read(AlertReaders.normalize(text))!;

/// Invented alerts, apart from the frozen corpus.
void main() {
  group('a transfer received is income', () {
    for (final text in const [
      r'Transferencia recibida por RD$2,000.00 en su cuenta *4321',
      r'Transferencia ACH recibida. Monto: RD$2,000.00',
      r'TRANSFERENCIA INTERBANCARIA RECIBIDA RD$2,000.00',
      r'Usted ha recibido una transferencia de RD$2,000.00 de PERSONA DEMO',
      r'Estimado cliente, ha recibido una transferencia por RD$2,000.00.',
      r'Le informamos que ha recibido RD$2,000.00 de PERSONA DEMO',
      r'Banco Demo: Ha recibido RD$2,000.00 de PERSONA DEMO',
      r'Usted recibió una nueva transferencia de RD$2,000.00',
      r'Persona Demo te envió RD$2,000.00',
      r'Persona Demo te ha transferido RD$2,000.00',
      r'Persona Demo te envió una transferencia de RD$2,000.00 por concepto de pago',
      r'Persona Demo le transfirió RD$2,000.00 a su cuenta *4321',
      r'Se realizó una transferencia de RD$2,000.00 a su favor',
      r'Se acreditó una transferencia de RD$2,000.00 en su cuenta *4321',
      r'Una transferencia por RD$2,000.00 fue acreditada a tu cuenta',
      r'Transferencia recibida. Concepto: pago de la compra. RD$2,000.00',
    ]) {
      test(text, () {
        final r = _read(text);
        expect(r.kind, AlertKind.income);
        expect(r.amountMinor, 200000);
      });
    }
  });

  group('money that goes out is never income', () {
    for (final text in const [
      r'Transferencia enviada por RD$2,000.00 a PERSONA DEMO',
      r'Su transferencia de RD$2,000.00 fue recibida por PERSONA DEMO',
      r'Transferencia recibida por el beneficiario: RD$2,000.00',
      r'El beneficiario ha recibido RD$2,000.00',
      r'Persona Demo ha recibido una transferencia de RD$2,000.00 desde su cuenta',
      r'Enviaste RD$2,000.00. El banco destino informa que ha recibido una transferencia',
      r'Usted le envió RD$2,000.00 a PERSONA DEMO',
      r'Se le envió RD$2,000.00 a PERSONA DEMO desde su cuenta',
      r'Se le ha transferido RD$2,000.00 a PERSONA DEMO',
      r'Le envió RD$2,000.00 a PERSONA DEMO',
      r'Se acreditó una transferencia de RD$2,000.00 a la cuenta de PERSONA DEMO',
      r'Transferencia de RD$2,000.00 a favor de PERSONA DEMO',
      r'Hemos recibido su pago de RD$2,000.00. Gracias',
      r'Pago de tarjeta recibido: RD$2,000.00',
    ]) {
      test(text, () => expect(_read(text).kind, isNot(AlertKind.income)));
    }

    test('a declined transfer stays declined', () {
      expect(_read(r'Transferencia recibida rechazada por RD$2,000.00').kind, AlertKind.declined);
    });
  });

  group('a shop in lower case after "en"', () {
    const shops = {
      r'Pagaste RD$300.00 en colmado la esquina con tu tarjeta 1234': 'colmado la esquina',
      r'Compra de RD$300.00 en farmacia demo.': 'farmacia demo',
      r'compra por rd$300.00 en supermercado el ejemplo el 12/12/2026': 'supermercado el ejemplo',
      r'Consumo en ferretería los pinos por RD$300.00': 'ferretería los pinos',
      r'Consumo en Farmacia demo por RD$300.00': null,
      r'Usaste tu tarjeta en pica pollo ejemplo: RD$300.00': 'pica pollo ejemplo',
      r'Compra de RD$300.00 en estación demo km 9, tarjeta *1234': 'estación demo km 9',
      'Compra de RD\$300.00 en restaurante del puerto\nTarjeta *1234': 'restaurante del puerto',
      r'Compra de RD$300.00 en farmacia demo aprobada': 'farmacia demo',
    };
    for (final e in shops.entries) {
      test(e.key, () => expect(_read(e.key).merchant, e.value));
    }
  });

  test('an amount whose currency is in lower case is read', () {
    expect(_read(r'compra por rd$300.00 en farmacia demo').amountMinor, 30000);
    expect(_read(r'consumo de us$ 12.50').currencyCode, 'USD');
  });

  group('no shop is made up in lower case', () {
    for (final text in const [
      r'Compra de RD$300.00 en farmacia con tu tarjeta',
      r'Compra de RD$300.00 en tienda',
      r'Compra de RD$300.00 en farmacia usando tu tarjeta',
      r'Compra de RD$300.00 en farmacia demo usando tu tarjeta',
      r'Compra de RD$300.00 en línea',
      r'Compra de RD$300.00 en pesos dominicanos',
      r'Compra de RD$300.00 en cuotas sin intereses',
      r'Compra de RD$300.00 en el comercio afiliado',
      r'Compra de RD$300.00 en tienda online',
      r'Compra de RD$300.00 en restaurante de tu preferencia',
      r'Compra de RD$300.00 en farmacia más cercana',
      r'Compra de RD$300.00. Gane el doble por cada compra en farmacia demo',
      r'Compra de RD$300.00. Descuentos en farmacia demo',
      r'Compra de RD$300.00 en farmacia y supermercado',
      r'Compra de RD$300.00 en tienda santiago',
      r'Compra de RD$300.00 en farmacia que no reconoces',
      r'Transferencia recibida de RD$300.00 en banco demo',
    ]) {
      test(text, () => expect(_read(text).merchant, isNull));
    }
  });
}
