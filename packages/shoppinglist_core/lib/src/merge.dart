import 'item.dart';
import 'list.dart';
import 'text.dart';

/// Combines two entries of the same thing, or null if they must stay apart.
///
/// Names must match by [normalizeName] and the check marks must agree. Amounts
/// add up within one unit; a missing amount counts as one next to a plain
/// count or `개`. Units are not converted.
Item? mergeItems(Item first, Item second) {
  if (normalizeName(first.name) != normalizeName(second.name) ||
      first.isChecked != second.isChecked) {
    return null;
  }
  var unit = first.unit;
  double? amount;
  final a = first.amount;
  final b = second.amount;
  if (a != null && b != null) {
    if (first.unit != second.unit) return null;
    amount = a + b;
  } else if (a != null || b != null) {
    unit = a != null ? first.unit : second.unit;
    if (unit.isNotEmpty && unit != '개') return null;
    amount = (a ?? b)! + 1;
  }
  if (amount != null) {
    if (amount > maxAmount) return null;
    amount = (amount * 1000).round() / 1000;
  }
  final memos = <String>{
    if (first.memo.isNotEmpty) first.memo,
    if (second.memo.isNotEmpty) second.memo,
  };
  return Item(
    id: first.id,
    name: first.name,
    amount: amount,
    unit: unit,
    memo: memos.join(', '),
    category: first.category.isNotEmpty ? first.category : second.category,
    isChecked: first.isChecked,
  );
}

/// Merging across a whole list.
extension MergeDuplicates on ShoppingList {
  /// Folds every mergeable item into its first occurrence.
  ShoppingList mergeDuplicates() {
    final result = <Item>[];
    for (final item in items) {
      var merged = false;
      for (var i = 0; i < result.length && !merged; i++) {
        final both = mergeItems(result[i], item);
        if (both != null) {
          result[i] = both;
          merged = true;
        }
      }
      if (!merged) result.add(item);
    }
    return copyWith(items: result);
  }
}
