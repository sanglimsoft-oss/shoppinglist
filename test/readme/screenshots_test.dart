// Walks through the main screens with made-up data. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoppinglist/app.dart';
import 'package:shoppinglist/data/providers.dart';
import 'package:shoppinglist/data/store.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import 'shot.dart';

class _MemoryStore implements Store {
  @override
  Future<void> save(AppData data) async {}
}

ShoppingList _list(
  String id,
  String name,
  List<(String, double?, String, String, bool)> items,
) => ShoppingList(
  id: id,
  name: name,
  items: [
    for (final (i, (name, amount, unit, category, done)) in items.indexed)
      Item(
        id: 'i$i',
        name: name,
        amount: amount,
        unit: unit,
        category: category,
        isChecked: done,
      ),
  ],
);

AppData _data() {
  var history = ItemHistory();
  for (final (name, category) in [
    ('Mint', 'Produce'),
    ('Milk', 'Dairy'),
    ('Milk', 'Dairy'),
    ('Mild cheddar', 'Dairy'),
    ('Mixed nuts', 'Pantry'),
  ]) {
    history = history.record(name, DateTime(2026, 12, 1), category: category);
  }
  return AppData(
    book: ShoppingBook([
      _list('l1', 'Weekly groceries', [
        ('Bananas', 6, '', 'Produce', false),
        ('Spinach', 1, 'bag', 'Produce', false),
        ('Tomatoes', 500, 'g', 'Produce', false),
        ('Milk', 2, 'l', 'Dairy', false),
        ('Greek yogurt', 4, '', 'Dairy', false),
        ('Eggs', 12, '', 'Dairy', true),
        ('Rice', 2, 'kg', 'Pantry', false),
        ('Olive oil', null, '', 'Pantry', true),
      ]),
      _list('l2', 'Hardware store', [
        ('Light bulbs', 2, '', '', false),
        ('Wood screws', 1, 'box', '', false),
        ('Paint tape', null, '', '', true),
      ]),
      _list('l3', 'Birthday party', [
        ('Candles', 1, 'pack', '', false),
        ('Balloons', 20, '', '', false),
        ('Paper plates', 2, 'packs', '', false),
        ('Lemonade', 3, 'l', '', false),
      ]),
    ]),
    history: history,
    groupByCategory: true,
  );
}

void main() {
  setUpAll(loadShotFonts);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(_MemoryStore()),
          initialDataProvider.overrideWithValue(_data()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 20)),
        ],
        child: const App(locale: Locale('en')),
      ),
    );
    await tester.pumpAndSettle();
    await saveShot(tester, 'home');

    await tester.tap(find.text('Weekly groceries'));
    await tester.pumpAndSettle();
    await saveShot(tester, 'list');

    await tester.enterText(find.byType(TextField), 'mi');
    await tester.pumpAndSettle();
    await saveShot(tester, 'add');
  });
}
