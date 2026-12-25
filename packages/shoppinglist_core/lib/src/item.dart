import 'text.dart';

/// Units a quantity can carry; an empty unit means a plain count.
const List<String> knownUnits = [
  '개', '병', '봉', '봉지', '팩', '캔', '박스', '상자', '묶음', '판', '단', '송이',
  '마리', '근', '장', '통', '줄', '모', '포기', '알', '인분', //
  'kg', 'g', 'mg', 'l', 'L', 'ml', 'mL', 'lb', 'oz', 'pcs', 'ea', //
  'pack', 'packs', 'can', 'cans', 'bottle', 'bottles', 'box', 'boxes', 'bag',
  'bags',
];

/// Smallest quantity accepted.
const double minAmount = 0.001;

/// Largest quantity accepted.
const double maxAmount = 1000000;

/// One thing to buy.
class Item {
  /// Creates an item; text fields are trimmed and single spaced.
  Item({
    required this.id,
    required String name,
    this.amount,
    this.unit = '',
    String memo = '',
    String category = '',
    this.isChecked = false,
  })  : name = tidy(name),
        memo = tidy(memo),
        category = tidy(category) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (this.name.isEmpty) throw ArgumentError.value(name, 'name');
    final a = amount;
    if (a != null && !(a >= minAmount && a <= maxAmount)) {
      throw ArgumentError.value(a, 'amount');
    }
    if (unit.isNotEmpty && (a == null || !knownUnits.contains(unit))) {
      throw ArgumentError.value(unit, 'unit');
    }
  }

  /// Reads an item written by [toJson]; throws [FormatException] if broken.
  factory Item.fromJson(Object? json) {
    if (json case {'id': final String id, 'name': final String name}) {
      final amount = json['amount'];
      final unit = json['unit'] ?? '';
      final memo = json['memo'] ?? '';
      final category = json['category'] ?? '';
      final checked = json['checked'] ?? false;
      if (amount is num? &&
          unit is String &&
          memo is String &&
          category is String &&
          checked is bool) {
        try {
          return Item(
            id: id,
            name: name,
            amount: amount?.toDouble(),
            unit: unit,
            memo: memo,
            category: category,
            isChecked: checked,
          );
        } on ArgumentError catch (e) {
          throw FormatException('invalid item: ${e.name}');
        }
      }
    }
    throw const FormatException('invalid item');
  }

  /// Identifier that is unique within a list.
  final String id;

  /// What to buy.
  final String name;

  /// How much, or null if not said.
  final double? amount;

  /// One of [knownUnits], or empty.
  final String unit;

  /// Free note.
  final String memo;

  /// Category name, or empty.
  final String category;

  /// Whether it is already in the basket.
  final bool isChecked;

  /// Returns a changed copy; [clearAmount] drops amount and unit.
  Item copyWith({
    String? id,
    String? name,
    double? amount,
    String? unit,
    bool clearAmount = false,
    String? memo,
    String? category,
    bool? isChecked,
  }) =>
      Item(
        id: id ?? this.id,
        name: name ?? this.name,
        amount: clearAmount ? null : amount ?? this.amount,
        unit: clearAmount ? '' : unit ?? this.unit,
        memo: memo ?? this.memo,
        category: category ?? this.category,
        isChecked: isChecked ?? this.isChecked,
      );

  /// JSON form of the item.
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        if (amount != null) 'amount': amount,
        if (unit.isNotEmpty) 'unit': unit,
        if (memo.isNotEmpty) 'memo': memo,
        if (category.isNotEmpty) 'category': category,
        if (isChecked) 'checked': true,
      };
}

/// Returns `prefix` plus one more than the highest number among [ids].
String nextId(String prefix, Iterable<String> ids) {
  var highest = 0;
  for (final id in ids) {
    if (!id.startsWith(prefix)) continue;
    final number = int.tryParse(id.substring(prefix.length)) ?? 0;
    if (number > highest) highest = number;
  }
  return '$prefix${highest + 1}';
}
