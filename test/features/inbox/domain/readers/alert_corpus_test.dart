import 'dart:convert';
import 'dart:io';

import 'package:finan_app/features/inbox/domain/readers/alert_reader.dart';
import 'package:flutter_test/flutter_test.dart';

/// Measures the readers against alerts written without looking at them.
///
/// Some company names in the alerts are real public companies; the amounts,
/// cards, dates and people are invented. The formats are made up too, not
/// copied from real messages of the institutions named. The corpus is frozen:
/// a miss is reported, never used to adjust a pattern.
void main() {
  test('reports how well the readers do on unseen alerts', () {
    final file = File('test/features/inbox/fixtures/alert_corpus.json');
    final entries = (jsonDecode(file.readAsStringSync()) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final alerts = entries.where((e) => e['kind'] != null).toList();

    expect(entries, hasLength(50));
    expect(entries.map((e) => e['id']).toSet(), hasLength(entries.length));
    expect(alerts.map((e) => e['bank']).toSet().length, greaterThanOrEqualTo(12));

    const details = ['last4', 'occurredOn', 'merchant'];
    final right = {for (final field in details) field: 0};
    final wrong = {for (final field in details) field: 0};
    final misses = <String>[];
    var core = 0;
    var ignored = 0;

    for (final entry in entries) {
      final id = entry['id'] as String;
      final read = AlertReaders.read(entry['text'] as String, baseCurrency: 'DOP');

      if (entry['kind'] == null) {
        if (read == null) {
          ignored++;
        } else {
          misses.add('$id kind expected=null got=${read.kind.name}');
        }
        continue;
      }

      final got = <String, Object?>{
        'kind': read?.kind.name,
        'amountMinor': read?.amountMinor,
        'currencyCode': read?.currencyCode,
        'last4': read?.last4,
        'occurredOn': read?.occurredOn,
        'merchant': read?.merchant,
      };
      var coreRight = true;
      for (final MapEntry(key: field, :value) in got.entries) {
        final expected = entry[field] as Object?;
        final matches = field == 'merchant'
            ? _normalize(value) == _normalize(expected)
            : value == expected;
        if (matches) {
          if (expected != null && right.containsKey(field)) {
            right[field] = right[field]! + 1;
          }
          continue;
        }
        misses.add('$id $field expected=$expected got=$value');
        if (!details.contains(field)) {
          coreRight = false;
        } else if (value != null) {
          wrong[field] = wrong[field]! + 1;
        }
      }
      if (coreRight) core++;
    }

    String score(String field) => '${right[field]}/${alerts.where((e) => e[field] != null).length}';
    final report = [
      'CORPUS core=$core/${alerts.length}'
          ' last4=${score('last4')}'
          ' date=${score('occurredOn')}'
          ' merchant=${score('merchant')}'
          ' wrongLast4=${wrong['last4']}'
          ' wrongDate=${wrong['occurredOn']}'
          ' wrongMerchant=${wrong['merchant']}'
          ' ignored=$ignored/${entries.length - alerts.length}',
      ...misses,
    ];
    // The printed report is the point of this test.
    // ignore: avoid_print
    print(report.join('\n'));

    // The best numbers so far: a change to the readers may only improve them.
    expect(core, greaterThanOrEqualTo(35), reason: 'core');
    expect(right['last4'], greaterThanOrEqualTo(26), reason: 'last4');
    expect(right['occurredOn'], greaterThanOrEqualTo(25), reason: 'date');
    expect(right['merchant'], greaterThanOrEqualTo(14), reason: 'merchant');
    expect(wrong, {'last4': 0, 'occurredOn': 0, 'merchant': 0});
    expect(ignored, greaterThanOrEqualTo(6), reason: 'ignored');
  });
}

String? _normalize(Object? merchant) =>
    (merchant as String?)?.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
