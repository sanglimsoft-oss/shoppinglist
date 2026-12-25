import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  test('unchecking all can be undone', () {
    final list = ShoppingList(id: 'l1', name: 'Store')
        .add('Milk')
        .add('Eggs')
        .add('Bread');
    final shopped = list.toggle(list.items[0].id).toggle(list.items[2].id);
    final ids = {
      for (final i in shopped.items)
        if (i.isChecked) i.id,
    };

    final again = shopped.uncheckAll();
    expect(again.items.any((i) => i.isChecked), isFalse);
    expect(
      [for (final i in again.checkAll(ids).items) i.isChecked],
      [true, false, true],
    );
  });
}
