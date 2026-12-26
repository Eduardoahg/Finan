import 'package:finan_app/features/inbox/domain/category_suggester.dart';
import 'package:flutter_test/flutter_test.dart';

PastExpense _past(String categoryId, {String description = 'TIENDA DEMO', String? counterparty}) =>
    (description: description, counterparty: counterparty, categoryId: categoryId);

/// [ids] newest first, all for the same shop.
String? _pick(List<String> ids) => CategorySuggester.pick('TIENDA DEMO', ids.map(_past));

void main() {
  test('nothing to learn from', () {
    expect(_pick([]), isNull);
    expect(CategorySuggester.pick('TIENDA DEMO', [_past('a', description: 'OTRA')]), isNull);
  });

  test('the only category used in the shop', () {
    expect(_pick(['a']), 'a');
  });

  test('two of the three newest win', () {
    expect(_pick(['a', 'a', 'b']), 'a');
    expect(_pick(['b', 'a', 'a']), 'a');
    expect(_pick(['a', 'b', 'a']), 'a');
  });

  test('with only two expenses, a correction wins', () {
    expect(_pick(['b', 'a']), 'b');
    expect(_pick(['b', 'b', 'a']), 'b');
    // One odd purchase does not change a settled shop.
    expect(_pick(['b', 'a', 'a']), 'a');
  });

  test('no clear category', () {
    expect(_pick(['a', 'b', 'c']), isNull);
    expect(_pick(['b', 'c', 'a', 'a', 'a', 'a']), isNull);
  });

  test('ignores case and repeated spaces, and reads the counterparty', () {
    expect(CategorySuggester.pick('TIENDA DEMO', [_past('a', description: 'tienda   demo')]), 'a');
    expect(
      CategorySuggester.pick('TIENDA DEMO', [
        _past('a', description: 'compra', counterparty: 'Tienda Demo'),
      ]),
      'a',
    );
  });

  test('an empty merchant matches nothing', () {
    expect(CategorySuggester.pick('', [_past('a', description: '')]), isNull);
  });
}
