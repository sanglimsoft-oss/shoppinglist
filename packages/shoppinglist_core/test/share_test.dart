import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  test('grouped text', () {
    var list = ShoppingList(id: 'l1', name: 'Home')
        .add('우유', amount: 2, unit: '개', category: '유제품')
        .add('휴지');
    list = list.toggle('i2');
    expect(shareText(list), '- [x] 휴지\n\n# 유제품\n- [ ] 우유 2개');
    expect(shareText(ShoppingList(id: 'l2', name: 'Empty')), '');
  });

  test('text reads back as the same items', () {
    var list = ShoppingList(id: 'l1', name: 'Home');
    for (final name in [
      '7 Up, diet',
      '아이폰 x2',
      '양파 2개',
      '- dash',
      '1. first',
      '"quoted"',
      'a // b',
      r'back\slash, "q"',
      '# hash',
    ]) {
      list = list.add(name, category: 'c');
    }
    list = list
        .add('오메가', amount: 3, memo: '저녁, 식후 // 매일')
        .add('rice', amount: 0.5, unit: 'kg');
    final again = ShoppingList(id: 'l1', name: 'Home').addText(shareText(list));
    Set<String> describe(ShoppingList l) => {
          for (final i in l.items)
            '${i.name}|${i.amount}|${i.unit}|${i.memo}|${i.category}',
        };
    expect(again.items.length, list.items.length);
    expect(describe(again), describe(list));
  });
}
