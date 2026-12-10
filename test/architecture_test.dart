import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the hard rules from CLAUDE.md that the analyzer cannot express.
void main() {
  final moneyCode =
      [
        ...Directory('lib/core/money').listSync(recursive: true),
        ...Directory('lib/features')
            .listSync(recursive: true)
            .where(
              (f) =>
                  f.path.contains('${Platform.pathSeparator}domain') ||
                  f.path.contains('${Platform.pathSeparator}data'),
            ),
      ].whereType<File>().where(
        (f) =>
            f.path.endsWith('.dart') &&
            !f.path.endsWith('.g.dart') &&
            !f.path.endsWith('.freezed.dart'),
      );

  String withoutComments(String source) =>
      source.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');

  test('no double/num in money, domain or data code', () {
    final offenders = <String>[];
    for (final file in moneyCode) {
      final code = withoutComments(file.readAsStringSync());
      if (RegExp(r'\b(double|num)\b|toDouble\(').hasMatch(code)) offenders.add(file.path);
    }
    expect(offenders, isEmpty);
  });

  test('domain layer does not import Flutter, Drift or data layers', () {
    final offenders = <String>[];
    for (final file in moneyCode.where((f) => f.path.contains('${Platform.pathSeparator}domain'))) {
      final code = file.readAsStringSync();
      if (RegExp(r"import 'package:(flutter|drift|material_ui)|/data/").hasMatch(code)) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('no print() calls in lib', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => RegExp(r'(^|[^\w.])print\(').hasMatch(withoutComments(f.readAsStringSync())))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });
}
