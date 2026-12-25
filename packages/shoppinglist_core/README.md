# shoppinglist_core

Core logic of the SanglimSoft Shopping List app, in pure Dart with no dependencies.

- Several lists with quantities, notes, check marks, categories and manual order
- Clearing checked items, and bringing them back
- Pasted text into items: bullets and check boxes, comma separated entries, quantities such as `우유 2개`, `2x milk`, `양파 1.5kg`, `eggs x12`
- Sharing as text grouped by category, which reads back as the same items
- Autocomplete ranked by use and recency, with Hangul initial search (`ㅇㅇ` finds `우유`)
- Merging duplicates, remembering categories, JSON

```dart
import 'package:shoppinglist_core/shoppinglist_core.dart';

void main() {
  final list = ShoppingList(id: 'l1', name: 'Home')
      .addText('- 2x milk\n- onions 1.5kg, bread // sliced');
  print(shareText(list));

  final now = DateTime.utc(2026);
  final history = ItemHistory().record('우유', now, category: '유제품');
  print(history.suggest('ㅇㅇ', now, inList: list).single.name); // 우유
}
```

## Limits

- A quantity is read only when a unit or `x` marks it; `12 eggs` and `milk 2` stay as names. Only the units in `knownUnits` are recognised.
- Ranges and fractions are not read.
- Merging does not convert units (`1kg` and `500g` stay apart).
- Text notes follow ` // `; lines such as `# Fruit` set the category.
- Nothing is stored; saving the JSON is up to your app.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
