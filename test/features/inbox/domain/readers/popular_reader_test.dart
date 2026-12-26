import 'dart:io';

import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/domain/readers/alert_reader.dart';
import 'package:finan_app/features/inbox/domain/readers/popular_reader.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture(String name) => File('test/features/inbox/fixtures/$name').readAsStringSync();

ReadAlert? _read(String name) => const PopularReader().read(AlertReaders.normalize(fixture(name)));

void main() {
  test('consumo with tabs joins a merchant split over two lines', () {
    final r = _read('popular_consumo_tabs.txt')!;
    expect(r.kind, AlertKind.expense);
    expect(r.amountMinor, 64998);
    expect(r.currencyCode, 'DOP');
    expect(r.occurredOn, '2026-12-19');
    expect(r.last4, '1111');
    expect(r.merchant, 'HELADOS DEMO PLAZA NORTE');
    expect(r.bankName, 'Banco Popular');
    expect(r.confidenceBp, 9500);
  });

  test('consumo as a pipe table reads the same', () {
    expect(_read('popular_consumo_pipes.txt'), _read('popular_consumo_tabs.txt'));
  });

  test('consumo with NBSP and CRLF reads the same', () {
    expect(_read('popular_consumo_nbsp_crlf.txt'), _read('popular_consumo_tabs.txt'));
  });

  test('declined e-mail with two versions gives one declined alert', () {
    final r = _read('popular_declinada_doble.txt')!;
    expect(r.kind, AlertKind.declined);
    expect(r.amountMinor, 500000);
    expect(r.occurredOn, '2026-10-31');
    expect(r.merchant, 'CAJERO DEMO SUR');
  });

  test('branch deposit is income with its channel', () {
    final r = _read('popular_deposito_sucursal.txt')!;
    expect(r.kind, AlertKind.income);
    expect(r.amountMinor, 5000000);
    expect(r.occurredOn, '2026-12-17');
    expect(r.last4, '2222');
    expect(r.channel, 'OFICINA CENTRO');
    expect(r.merchant, isNull);
  });

  test('deposit copied from the preview line, without commas', () {
    final r = _read('popular_deposito_vista_previa.txt')!;
    expect(r.kind, AlertKind.income);
    expect(r.amountMinor, 5000000);
    expect(r.channel, 'OFICINA CENTRO');
  });

  test('branch withdrawal', () {
    final r = _read('popular_retiro_sucursal.txt')!;
    expect(r.kind, AlertKind.withdrawal);
    expect(r.amountMinor, 2000000);
    expect(r.occurredOn, '2026-11-06');
    expect(r.channel, 'OFICINA NORTE');
  });

  test('digital transfer received is income', () {
    final r = _read('popular_transferencia_recibida.txt')!;
    expect(r.kind, AlertKind.income);
    expect(r.occurredOn, '2026-11-05');
    expect(r.channel, 'APP POPULAR');
  });

  test('text of another bank is not read by the Popular reader', () {
    expect(const PopularReader().read('Compra aprobada por RD\$100.00 en TIENDA X'), isNull);
  });

  test('AlertReaders.read prefers the Popular reader', () {
    final r = AlertReaders.read(fixture('popular_consumo_tabs.txt'), baseCurrency: 'DOP')!;
    expect(r.bankName, 'Banco Popular');
    expect(r.merchant, 'HELADOS DEMO PLAZA NORTE');
  });

  test('an empty merchant cell is not the status', () {
    for (final status in ['Aprobada', 'Declinada', 'No posee PIN']) {
      final r = const PopularReader().read(
        'Gracias por utilizar su VISA, terminada en 1234.\n'
        'Monto | Moneda | Fecha | Comercio | Estatus\n'
        'RD\$450.25 | Peso dominicano | 15/12/2026 |  | $status\n'
        'En caso de requerir mayor información',
      )!;
      expect(r.merchant, isNull, reason: status);
    }
  });
}
