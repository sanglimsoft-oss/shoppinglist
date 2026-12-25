import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import 'store.dart';

/// Overridden in `main` with the file on the device.
final storeProvider = Provider<Store>((ref) => throw UnimplementedError());

final initialDataProvider = Provider<AppData>((ref) => AppData());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Hands text to the system share sheet.
final shareProvider = Provider<Future<void> Function(String, Rect?)>(
  (ref) => (text, origin) async {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
  },
);

/// Set when the latest change could not be written.
final saveFailedProvider = NotifierProvider<SaveFailed, bool>(SaveFailed.new);

class SaveFailed extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final dataProvider = NotifierProvider<DataNotifier, AppData>(DataNotifier.new);

/// What [DataNotifier.addTyped] did.
enum AddResult { added, alreadyThere, nothing }

class DataNotifier extends Notifier<AppData> {
  @override
  AppData build() => ref.watch(initialDataProvider);

  void _set(AppData next) {
    state = next;
    final failed = ref.read(saveFailedProvider.notifier);
    ref
        .read(storeProvider)
        .save(next)
        .then((_) => failed.set(false), onError: (_) => failed.set(true));
  }

  ShoppingList? _find(String listId) {
    for (final list in state.book.lists) {
      if (list.id == listId) return list;
    }
    return null;
  }

  /// Applies [change] to a list that may have been deleted meanwhile.
  void edit(String listId, ShoppingList Function(ShoppingList) change) {
    final list = _find(listId);
    if (list == null) return;
    _set(state.copyWith(book: state.book.update(change(list))));
  }

  String addList(String name) {
    final book = state.book.addList(name);
    _set(state.copyWith(book: book));
    return book.lists.last.id;
  }

  void renameList(String listId, String name) =>
      edit(listId, (l) => l.copyWith(name: name));

  void removeList(String listId) {
    if (_find(listId) == null) return;
    _set(state.copyWith(book: state.book.removeList(listId)));
  }

  void moveList(int from, int to) =>
      _set(state.copyWith(book: state.book.moveList(from, to)));

  /// Adds what was typed into the input field.
  ///
  /// A checked item of the same name is unchecked again instead of being
  /// added twice.
  AddResult addTyped(String listId, String text) {
    var list = _find(listId);
    final parsed = parseItems(text);
    if (list == null || parsed.isEmpty) return AddResult.nothing;
    var history = state.history;
    var changed = false;
    for (final p in parsed) {
      final key = normalizeName(p.name);
      final category = p.category.isNotEmpty
          ? p.category
          : history.categoryFor(p.name);
      final same = list!.items.where((i) => normalizeName(i.name) == key);
      final open = same.where((i) => !i.isChecked).firstOrNull;
      final done = same.where((i) => i.isChecked).firstOrNull;
      final item = p.toItem('new').copyWith(category: category);
      if (open != null) {
        if (p.amount == null) {
          // A note alone must not count as one more.
          if (p.memo.isEmpty || open.memo.contains(item.memo)) continue;
          final memo = [open.memo, item.memo].where((m) => m.isNotEmpty);
          list = list.update(open.copyWith(memo: memo.join(', ')));
        } else {
          final merged = mergeItems(open, item);
          list = merged != null ? list.update(merged) : _append(list, item);
        }
      } else if (done != null) {
        list = list.update(
          done.copyWith(
            isChecked: false,
            amount: p.amount,
            unit: p.amount == null ? null : p.unit,
            memo: p.memo.isEmpty ? null : p.memo,
          ),
        );
      } else {
        list = _append(list, item);
      }
      changed = true;
      history = history.record(
        p.name,
        ref.read(clockProvider)(),
        category: category,
      );
    }
    if (!changed) return AddResult.alreadyThere;
    _set(state.copyWith(book: state.book.update(list!), history: history));
    return AddResult.added;
  }

  ShoppingList _append(ShoppingList list, Item item) => list.add(
    item.name,
    amount: item.amount,
    unit: item.unit,
    memo: item.memo,
    category: item.category,
  );

  /// Appends every item found in pasted text and returns how many.
  int importText(String listId, String text) {
    final list = _find(listId);
    final parsed = parseItems(text);
    if (list == null || parsed.isEmpty) return 0;
    var history = state.history;
    final items = List.of(list.items);
    for (final p in parsed) {
      final category = p.category.isNotEmpty
          ? p.category
          : history.categoryFor(p.name);
      final id = nextId('i', items.map((i) => i.id));
      items.add(p.toItem(id).copyWith(category: category));
      history = history.record(
        p.name,
        ref.read(clockProvider)(),
        category: category,
      );
    }
    _set(
      state.copyWith(
        book: state.book.update(list.copyWith(items: items)),
        history: history,
      ),
    );
    return parsed.length;
  }

  /// Saves an edited item and remembers its category.
  void saveItem(String listId, Item item) {
    final list = _find(listId);
    if (list == null || !list.items.any((i) => i.id == item.id)) return;
    _set(
      state.copyWith(
        book: state.book.update(list.update(item)),
        history: state.history.setCategory(item.name, item.category),
      ),
    );
  }

  ClearedItems removeItem(String listId, String itemId) {
    final list = _find(listId);
    final index = list?.items.indexWhere((i) => i.id == itemId) ?? -1;
    if (index < 0) return ClearedItems(const []);
    final removed = ClearedItems([(index: index, item: list!.items[index])]);
    edit(listId, (l) => l.remove(itemId));
    return removed;
  }

  ClearedItems clearChecked(String listId) {
    final list = _find(listId);
    if (list == null) return ClearedItems(const []);
    final result = list.clearChecked();
    edit(listId, (_) => result.list);
    return result.cleared;
  }

  void restore(String listId, ClearedItems cleared) =>
      edit(listId, (l) => l.restore(cleared));

  void forget(String name) =>
      _set(state.copyWith(history: state.history.forget(name)));

  void clearHistory() => _set(state.copyWith(history: ItemHistory()));

  void setLargeText(bool value) => _set(state.copyWith(largeText: value));

  void setGroupByCategory(bool value) =>
      _set(state.copyWith(groupByCategory: value));
}
