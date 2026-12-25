import 'item.dart';
import 'text.dart';

/// An item read from text, before it gets an id.
class ParsedItem {
  /// Creates a parse result.
  const ParsedItem({
    required this.name,
    this.amount,
    this.unit = '',
    this.memo = '',
    this.category = '',
    this.isChecked = false,
  });

  /// What to buy.
  final String name;

  /// How much, or null if the text did not clearly say.
  final double? amount;

  /// Unit of [amount], or empty.
  final String unit;

  /// Text after ` // `.
  final String memo;

  /// Category from the closest `# heading` above.
  final String category;

  /// Whether the line carried a check mark.
  final bool isChecked;

  /// Turns the result into an [Item].
  Item toItem(String id) => Item(
        id: id,
        name: name,
        amount: amount,
        unit: unit,
        memo: memo,
        category: category,
        isChecked: isChecked,
      );
}

const String _number = r'((?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?)';

// Longest first, so that a unit is never cut short.
final String _unit =
    '(${(List.of(knownUnits)..sort((a, b) => b.length - a.length)).join('|')})';

final RegExp _heading = RegExp(r'^#{1,6}\s+(.+)$');
final RegExp _marker = RegExp(
  r'^(?:(\[[xX✓✔]\]|[✓✔☑✅])|\[\s?\]|[☐□■▪◦‣•·●○]|[-*+–—](?=\s|\[|$)|\d{1,3}[.)](?!\d))\s*',
);
final RegExp _quoted = RegExp(r'^"((?:[^"\\]|\\.)*)"(.*)$');
final RegExp _countBefore = RegExp('^$_number\\s*[x×*]\\s+(.+)\$');
final RegExp _countAfter = RegExp('^(.+?)(?:\\s+[x*]|\\s*×)\\s*$_number\$');
final RegExp _unitAfter = RegExp('^(.+?)\\s+$_number\\s*$_unit\$');
final RegExp _unitAttached = RegExp('^(.*[가-힣])$_number$_unit\$');
final RegExp _unitBefore = RegExp('^$_number\\s*$_unit\\s+(.+)\$');

/// Reads pasted text: one or more items per line, separated by commas.
///
/// Bullets, numbering and check boxes are removed, `# name` lines set the
/// category, and a quantity is taken only when it is unambiguous. Text in
/// double quotes is kept as the name.
List<ParsedItem> parseItems(String text) {
  final result = <ParsedItem>[];
  var category = '';
  for (final raw in text.split(RegExp(r'\r\n?|\n'))) {
    var line = raw.trim();
    final heading = _heading.firstMatch(line);
    if (heading != null) {
      category = tidy(heading[1]!);
      continue;
    }
    var checked = false;
    for (var m = _marker.firstMatch(line);
        m != null;
        m = _marker.firstMatch(line)) {
      checked = checked || m[1] != null;
      line = line.substring(m.end);
    }
    for (final (body, memo) in _split(line)) {
      final (name, amount, unit) = _quantity(body);
      if (name.isEmpty) continue;
      result.add(ParsedItem(
        name: name,
        amount: amount,
        unit: unit,
        memo: memo,
        category: category,
        isChecked: checked,
      ));
    }
  }
  return result;
}

// Splits a line at commas that are not inside quotes, brackets or a number.
List<(String, String)> _split(String line) {
  final parts = <(String, String)>[];
  final buffer = StringBuffer();
  var depth = 0;
  var quoted = false;
  void flush([String memo = '']) {
    parts.add((buffer.toString().trim(), tidy(memo)));
    buffer.clear();
  }

  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (quoted) {
      buffer.write(char);
      if (char == r'\' && i + 1 < line.length) {
        buffer.write(line[++i]);
      } else if (char == '"') {
        quoted = false;
      }
      continue;
    }
    if (char == '"' && buffer.toString().trim().isEmpty) {
      quoted = _quoted.hasMatch(line.substring(i));
    } else if (char == '(') {
      depth++;
    } else if (char == ')' && depth > 0) {
      depth--;
    } else if (char.trim().isEmpty &&
        line.startsWith('//', i + 1) &&
        (i + 3 >= line.length || line[i + 3].trim().isEmpty)) {
      flush(line.substring(i + 3));
      return parts;
    } else if (depth == 0 && ',，、'.contains(char)) {
      final inNumber = i > 0 &&
          RegExp(r'\d').hasMatch(line[i - 1]) &&
          RegExp(r'^\d{3}(?!\d)').hasMatch(line.substring(i + 1));
      if (!inNumber) {
        flush();
        continue;
      }
    }
    buffer.write(char);
  }
  flush();
  return parts;
}

(String, double?, String) _quantity(String body) {
  final quoted = _quoted.firstMatch(body);
  if (quoted != null) {
    final name =
        tidy(quoted[1]!.replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!));
    final rest = quoted[2]!.trim();
    if (rest.isEmpty) return (name, null, '');
    final count = RegExp('^[x×]\\s*$_number\$').firstMatch(rest);
    final measured = RegExp('^$_number\\s*$_unit\$').firstMatch(rest);
    final amount = _amount(count?[1] ?? measured?[1]);
    if (amount != null) return (name, amount, measured?[2] ?? '');
  }

  (String, double?, String)? take(String name, String number, String unit) {
    final amount = _amount(number);
    final cleaned = tidy(name);
    // "2 ~ 3" or "1 + 1" is a range or a deal, not a quantity.
    if (amount == null ||
        cleaned.isEmpty ||
        RegExp(r'[-~+/]$').hasMatch(cleaned)) {
      return null;
    }
    return (cleaned, amount, unit);
  }

  RegExpMatch? m;
  (String, double?, String)? found;
  if ((m = _countBefore.firstMatch(body)) != null) {
    found = take(m![2]!, m[1]!, '');
  } else if ((m = _countAfter.firstMatch(body)) != null) {
    found = take(m![1]!, m[2]!, '');
  } else if ((m =
          _unitAfter.firstMatch(body) ?? _unitAttached.firstMatch(body)) !=
      null) {
    found = take(m![1]!, m[2]!, m[3]!);
  } else if ((m = _unitBefore.firstMatch(body)) != null) {
    found = take(m![3]!, m[1]!, m[2]!);
  }
  return found ?? (tidy(body), null, '');
}

double? _amount(String? text) {
  if (text == null) return null;
  final value = double.parse(text.replaceAll(',', ''));
  return value >= minAmount && value <= maxAmount ? value : null;
}
