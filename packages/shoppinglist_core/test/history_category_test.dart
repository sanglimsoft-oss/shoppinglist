import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  test('setCategory changes the category without counting a use', () {
    final history = ItemHistory()
        .record('Milk', DateTime(2026), category: 'Dairy')
        .setCategory('milk', '');
    expect(history.entries.single.count, 1);
    expect(history.categoryFor('Milk'), '');
    expect(history.setCategory('Eggs', 'Dairy').entries, hasLength(1));
  });
}
