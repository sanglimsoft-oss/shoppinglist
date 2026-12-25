import 'item.dart';
import 'list.dart';
import 'parser.dart';

/// Writes an amount without a needless `.0`.
String formatAmount(double amount) => amount == amount.roundToDouble()
    ? amount.round().toString()
    : amount.toString();

/// One item as a check box line that [parseItems] reads back unchanged.
String formatLine(Item item) {
  String line(String name) {
    final amount = item.amount;
    final quantity = amount == null
        ? ''
        : item.unit.isEmpty
            ? ' x${formatAmount(amount)}'
            : ' ${formatAmount(amount)}${item.unit}';
    final memo = item.memo.isEmpty ? '' : ' // ${item.memo}';
    return '- [${item.isChecked ? 'x' : ' '}] $name$quantity$memo';
  }

  final plain = line(item.name);
  final read = parseItems(plain);
  if (read.length == 1 &&
      read.single.name == item.name &&
      read.single.amount == item.amount &&
      read.single.unit == item.unit &&
      read.single.memo == item.memo) {
    return plain;
  }
  final escaped = item.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  return line('"$escaped"');
}

/// The list as text grouped by category, ready to send to someone.
String shareText(ShoppingList list) => [
      for (final MapEntry(key: category, value: items)
          in list.byCategory().entries)
        [
          if (category.isNotEmpty) '# $category',
          for (final item in items) formatLine(item),
        ].join('\n'),
    ].join('\n\n');
