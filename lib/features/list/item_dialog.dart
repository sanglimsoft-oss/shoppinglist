import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import '../../core/strings.dart';
import '../../data/providers.dart';

Future<void> editItem(
  BuildContext context,
  WidgetRef ref,
  String listId,
  Item item,
) async {
  final data = ref.read(dataProvider);
  final categories = <String>{
    for (final list in data.book.lists)
      for (final i in list.items) i.category,
    for (final e in data.history.entries) e.category,
  }..remove('');
  final changed = await showDialog<Item>(
    context: context,
    builder: (_) =>
        _ItemDialog(item: item, categories: categories.toList()..sort()),
  );
  if (changed != null) {
    ref.read(dataProvider.notifier).saveItem(listId, changed);
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({required this.item, required this.categories});

  final Item item;
  final List<String> categories;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _amount = TextEditingController(
    text: widget.item.amount == null ? '' : formatAmount(widget.item.amount!),
  );
  late final _memo = TextEditingController(text: widget.item.memo);
  late final _category = TextEditingController(text: widget.item.category);
  late String _unit = widget.item.unit;
  bool _badName = false;
  bool _badAmount = false;

  @override
  void dispose() {
    for (final c in [_name, _amount, _memo, _category]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = tidy(_name.text);
    final typed = _amount.text.trim();
    // "1,000" is a thousand, as in pasted text; "1,5" is one and a half.
    final text = RegExp(r'^[1-9]\d{0,2}(,\d{3})+(\.\d+)?$').hasMatch(typed)
        ? typed.replaceAll(',', '')
        : typed.replaceAll(',', '.');
    final amount = double.tryParse(text);
    final badAmount =
        text.isNotEmpty &&
        !(amount != null && amount >= minAmount && amount <= maxAmount);
    setState(() {
      _badName = name.isEmpty;
      _badAmount = badAmount;
    });
    if (_badName || _badAmount) return;
    Navigator.pop(
      context,
      Item(
        id: widget.item.id,
        name: name,
        amount: amount,
        unit: amount == null ? '' : _unit,
        memo: _memo.text,
        category: _category.text,
        isChecked: widget.item.isChecked,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(context.t('Edit item', '품목 수정')),
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: context.t('Name', '이름'),
              errorText: _badName
                  ? context.t('Enter a name', '이름을 입력하세요')
                  : null,
            ),
          ),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: context.t('Quantity', '수량'),
              errorText: _badAmount
                  ? context.t('Enter a number', '숫자를 입력하세요')
                  : null,
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _unit,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.t('Unit', '단위')),
            items: [
              DropdownMenuItem(value: '', child: Text(context.t('None', '없음'))),
              for (final unit in knownUnits)
                DropdownMenuItem(value: unit, child: Text(unit)),
            ],
            onChanged: (value) => _unit = value ?? '',
          ),
          TextField(
            controller: _memo,
            decoration: InputDecoration(labelText: context.t('Note', '메모')),
          ),
          TextField(
            controller: _category,
            decoration: InputDecoration(labelText: context.t('Category', '분류')),
          ),
          if (widget.categories.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final category in widget.categories)
                    ActionChip(
                      label: Text(category),
                      onPressed: () => _category.text = category,
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.t('Cancel', '취소')),
      ),
      FilledButton(onPressed: _save, child: Text(context.t('Save', '저장'))),
    ],
  );
}
