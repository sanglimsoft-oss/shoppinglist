import 'item.dart';
import 'list.dart';

/// All shopping lists of a user, in display order.
class ShoppingBook {
  /// Creates a book; throws [ArgumentError] on duplicate list ids.
  ShoppingBook([List<ShoppingList> lists = const []])
      : lists = List.unmodifiable(lists) {
    if ({for (final l in this.lists) l.id}.length != this.lists.length) {
      throw ArgumentError.value(lists, 'lists', 'duplicate id');
    }
  }

  /// Reads a book written by [toJson]; throws [FormatException] if broken.
  factory ShoppingBook.fromJson(Object? json) {
    if (json case {'version': 1, 'lists': final List<Object?> lists}) {
      try {
        return ShoppingBook([for (final l in lists) ShoppingList.fromJson(l)]);
      } on ArgumentError catch (e) {
        throw FormatException('invalid book: ${e.name}');
      }
    }
    throw const FormatException('not a version 1 book');
  }

  /// The lists.
  final List<ShoppingList> lists;

  /// The list with [id]; throws [ArgumentError] if absent.
  ShoppingList list(String id) => lists[_indexOf(id)];

  /// Appends an empty list under a fresh id.
  ShoppingBook addList(String name) => ShoppingBook([
        ...lists,
        ShoppingList(id: nextId('l', lists.map((l) => l.id)), name: name),
      ]);

  /// Replaces the list with the same id.
  ShoppingBook update(ShoppingList changed) {
    _indexOf(changed.id);
    return ShoppingBook([
      for (final l in lists) l.id == changed.id ? changed : l,
    ]);
  }

  /// Removes the list with [id].
  ShoppingBook removeList(String id) {
    final index = _indexOf(id);
    return ShoppingBook(List.of(lists)..removeAt(index));
  }

  /// Moves the list at [from] so that it ends up at index [to].
  ShoppingBook moveList(int from, int to) {
    RangeError.checkValidIndex(from, lists, 'from');
    RangeError.checkValidIndex(to, lists, 'to');
    final moved = List.of(lists);
    moved.insert(to, moved.removeAt(from));
    return ShoppingBook(moved);
  }

  /// JSON form of the book.
  Map<String, Object?> toJson() => {
        'version': 1,
        'lists': [for (final l in lists) l.toJson()],
      };

  int _indexOf(String id) {
    final index = lists.indexWhere((l) => l.id == id);
    if (index < 0) throw ArgumentError.value(id, 'id', 'unknown list');
    return index;
  }
}
