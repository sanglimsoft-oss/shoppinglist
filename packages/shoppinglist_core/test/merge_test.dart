import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  test('adds amounts of the same thing', () {
    final list = ShoppingList(id: 'l1', name: 'n')
        .addText('우유, 방울 토마토 200g, 우유 x2, 방울토마토 300g, 우유 1l')
        .mergeDuplicates();
    expect(
      list.items.map((i) => (i.name, i.amount, i.unit)),
      [('우유', 3, ''), ('방울 토마토', 500, 'g'), ('우유', 1, 'l')],
    );
  });

  test('checked items stay apart and memos join', () {
    Item item(String id, {String memo = '', bool checked = false}) =>
        Item(id: id, name: 'Milk', memo: memo, isChecked: checked);
    expect(mergeItems(item('1'), item('2', checked: true)), isNull);
    final both = mergeItems(item('1', memo: 'a'), item('2', memo: 'b'))!;
    expect((both.memo, both.amount), ('a, b', null));
  });

  test('name keys', () {
    expect(normalizeName(' Ice  Cream '), 'icecream');
    // Decomposed jamo for the syllables of "한글".
    expect(
      normalizeName('\u1112\u1161\u11AB\u1100\u1173\u11AF'),
      '한글',
    );
  });
}
