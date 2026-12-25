import 'item.dart';
import 'parser.dart';
import 'text.dart';

/// Items removed by [ShoppingList.clearChecked], kept so they can come back.
class ClearedItems {
  /// Keeps each removed item with the index it had.
  ClearedItems(List<({int index, Item item})> entries)
      : entries = List.unmodifiable(entries);

  /// Removed items in list order.
  final List<({int index, Item item})> entries;

  /// Whether nothing was removed.
  bool get isEmpty => entries.isEmpty;
}

/// A named list; the order of [items] is the order on screen.
class ShoppingList {
  /// Creates a list; throws [ArgumentError] on duplicate item ids.
  ShoppingList({
    required this.id,
    required String name,
    List<Item> items = const [],
  })  : name = tidy(name),
        items = List.unmodifiable(items) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (this.name.isEmpty) throw ArgumentError.value(name, 'name');
    if ({for (final i in this.items) i.id}.length != this.items.length) {
      throw ArgumentError.value(items, 'items', 'duplicate id');
    }
  }

  /// Reads a list written by [toJson]; throws [FormatException] if broken.
  factory ShoppingList.fromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'items': final List<Object?> items,
        }) {
      try {
        return ShoppingList(
          id: id,
          name: name,
          items: [for (final i in items) Item.fromJson(i)],
        );
      } on ArgumentError catch (e) {
        throw FormatException('invalid list: ${e.name}');
      }
    }
    throw const FormatException('invalid list');
  }

  /// Identifier that is unique within a book.
  final String id;

  /// Title of the list.
  final String name;

  /// The items in order.
  final List<Item> items;

  /// Returns a changed copy.
  ShoppingList copyWith({String? name, List<Item>? items}) => ShoppingList(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
      );

  /// Appends a new item under a fresh id.
  ShoppingList add(
    String name, {
    double? amount,
    String unit = '',
    String memo = '',
    String category = '',
  }) =>
      copyWith(items: [
        ...items,
        Item(
          id: nextId('i', items.map((i) => i.id)),
          name: name,
          amount: amount,
          unit: unit,
          memo: memo,
          category: category,
        ),
      ]);

  /// Appends everything [parseItems] finds in [text].
  ShoppingList addText(String text) {
    var result = this;
    for (final parsed in parseItems(text)) {
      result = result.copyWith(items: [
        ...result.items,
        parsed.toItem(nextId('i', result.items.map((i) => i.id))),
      ]);
    }
    return result;
  }

  /// Replaces the item with the same id; throws [ArgumentError] if absent.
  ShoppingList update(Item item) {
    _indexOf(item.id);
    return copyWith(items: [
      for (final i in items) i.id == item.id ? item : i,
    ]);
  }

  /// Removes the item with [id].
  ShoppingList remove(String id) {
    final index = _indexOf(id);
    return copyWith(items: List.of(items)..removeAt(index));
  }

  /// Flips the check mark of an item.
  ShoppingList toggle(String id) {
    final item = items[_indexOf(id)];
    return update(item.copyWith(isChecked: !item.isChecked));
  }

  /// Removes every check mark, so the list can be shopped again.
  ShoppingList uncheckAll() => copyWith(items: [
        for (final i in items) i.isChecked ? i.copyWith(isChecked: false) : i,
      ]);

  /// Checks the items with [ids] again; ids no longer present are ignored.
  ShoppingList checkAll(Set<String> ids) => copyWith(items: [
        for (final i in items)
          ids.contains(i.id) ? i.copyWith(isChecked: true) : i,
      ]);

  /// Moves the item at [from] so that it ends up at index [to].
  ShoppingList move(int from, int to) {
    RangeError.checkValidIndex(from, items, 'from');
    RangeError.checkValidIndex(to, items, 'to');
    final moved = List.of(items);
    moved.insert(to, moved.removeAt(from));
    return copyWith(items: moved);
  }

  /// Splits off the checked items.
  ({ShoppingList list, ClearedItems cleared}) clearChecked() => (
        list: copyWith(items: [
          for (final i in items)
            if (!i.isChecked) i,
        ]),
        cleared: ClearedItems([
          for (var i = 0; i < items.length; i++)
            if (items[i].isChecked) (index: i, item: items[i]),
        ]),
      );

  /// Puts cleared items back where they were.
  ///
  /// Items added since then stay; an id taken in the meantime is replaced.
  ShoppingList restore(ClearedItems cleared) {
    final result = List.of(items);
    for (final (:index, :item) in cleared.entries) {
      final ids = result.map((i) => i.id);
      final back =
          ids.contains(item.id) ? item.copyWith(id: nextId('i', ids)) : item;
      result.insert(index < result.length ? index : result.length, back);
    }
    return copyWith(items: result);
  }

  /// Items grouped by category: no category first, then by first appearance.
  Map<String, List<Item>> byCategory() {
    final groups = <String, List<Item>>{
      if (items.any((i) => i.category.isEmpty)) '': [],
    };
    for (final item in items) {
      groups.putIfAbsent(item.category, () => []).add(item);
    }
    return groups;
  }

  /// JSON form of the list.
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'items': [for (final i in items) i.toJson()],
      };

  int _indexOf(String id) {
    final index = items.indexWhere((i) => i.id == id);
    if (index < 0) throw ArgumentError.value(id, 'id', 'unknown item');
    return index;
  }
}
