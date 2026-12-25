import 'dart:convert';

import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  ShoppingList abc() =>
      ShoppingList(id: 'l1', name: 'Home').addText('a, b, c, d');
  List<String> names(ShoppingList l) => [for (final i in l.items) i.name];

  test('move, update and remove', () {
    expect(names(abc().move(0, 2)), ['b', 'c', 'a', 'd']);
    expect(names(abc().remove('i2')), ['a', 'c', 'd']);
    expect(() => abc().move(0, 4), throwsRangeError);
    expect(() => abc().remove('zz'), throwsArgumentError);
  });

  test('clear checked and bring back', () {
    final (:list, :cleared) = abc().toggle('i1').toggle('i3').clearChecked();
    expect(names(list), ['b', 'd']);
    expect(names(list.restore(cleared)), ['a', 'b', 'c', 'd']);
    final grown = list.remove('i4').add('e').restore(cleared);
    expect(names(grown), ['a', 'b', 'c', 'e']);
    expect({for (final i in grown.items) i.id}.length, 4);
  });

  test('book of lists', () {
    var book = ShoppingBook().addList('A').addList('B');
    book = book.update(book.list('l1').add('x')).moveList(1, 0);
    expect(book.lists.map((l) => l.name), ['B', 'A']);
    expect(book.removeList('l2').lists.single.items.single.name, 'x');
    final json = jsonDecode(jsonEncode(book.toJson())) as Map<String, Object?>;
    json['extra'] = 1;
    expect(ShoppingBook.fromJson(json).toJson(), book.toJson());
  });

  test('broken JSON', () {
    Map<String, Object?> book(Object? item) => {
          'version': 1,
          'lists': [
            {
              'id': 'l1',
              'name': 'n',
              'items': [item],
            },
          ],
        };
    for (final bad in <Object?>[
      null,
      {'version': 2, 'lists': <Object?>[]},
      book(3),
      book({'id': 'i1', 'name': ' '}),
      book({'id': 'i1', 'name': 'a', 'amount': -1}),
      book({'id': 'i1', 'name': 'a', 'unit': 'kg'}),
      book({'id': 'i1', 'name': 'a', 'checked': 'yes'}),
    ]) {
      expect(
        () => ShoppingBook.fromJson(bad),
        throwsFormatException,
        reason: '$bad',
      );
    }
  });
}
