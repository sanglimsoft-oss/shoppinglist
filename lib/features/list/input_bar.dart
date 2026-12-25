import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import '../../core/strings.dart';
import '../../data/providers.dart';

/// Quotes a remembered name so that the parser keeps it unchanged.
String _quote(String name) =>
    '"${name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

/// The one-handed controls at the bottom of a list: suggestions, clearing of
/// checked items and the input field.
class InputBar extends ConsumerStatefulWidget {
  const InputBar({
    super.key,
    required this.listId,
    required this.onClearChecked,
    required this.onMessage,
  });

  final String listId;
  final VoidCallback onClearChecked;
  final ValueChanged<String> onMessage;

  @override
  ConsumerState<InputBar> createState() => _InputBarState();
}

class _InputBarState extends ConsumerState<InputBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String text) {
    final result = ref
        .read(dataProvider.notifier)
        .addTyped(widget.listId, text);
    if (result == AddResult.nothing) return;
    if (result == AddResult.alreadyThere) {
      widget.onMessage(context.t('Already on the list.', '이미 목록에 있습니다.'));
    }
    _text.clear();
    setState(() {});
  }

  void _forget(String name) {
    ref.read(dataProvider.notifier).forget(name);
    widget.onMessage(
      context.t('Removed "$name" from suggestions.', '"$name"을(를) 추천에서 뺐습니다.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final list = data.book.lists.where((l) => l.id == widget.listId).first;
    final checked = list.items.where((i) => i.isChecked).length;
    final query = _text.text.trim();
    final showClear = query.isEmpty && checked > 0;
    // Checked items stay on offer, so that they can be unchecked by name.
    final open = {
      for (final item in list.items)
        if (!item.isChecked) normalizeName(item.name),
    };
    final suggestions = showClear || (query.isEmpty && !_focus.hasFocus)
        ? const <String>[]
        : data.history
              .suggest(
                query,
                ref.read(clockProvider)(),
                limit: data.history.entries.length,
              )
              .map((s) => s.name)
              .where((name) => !open.contains(normalizeName(name)))
              .take(8)
              .toList();
    final left = list.items.length - checked;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: slCorners,
      // Scrolls when the keyboard leaves too little height (landscape, large
      // text); reversed so that the input field stays in view.
      child: SingleChildScrollView(
        reverse: true,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, SlGap.s, 12, SlGap.s),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (list.items.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.t('$left left', '$left개 남음'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (showClear)
                        TextButton.icon(
                          onPressed: widget.onClearChecked,
                          icon: const Icon(Icons.remove_done),
                          label: Text(
                            context.t(
                              'Clear checked ($checked)',
                              '체크한 항목 지우기 ($checked)',
                            ),
                          ),
                        ),
                    ],
                  ),
                if (suggestions.isNotEmpty)
                  // Keeps the field focused while a chip is tapped.
                  TextFieldTapRegion(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final name in suggestions)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: GestureDetector(
                                onLongPress: () => _forget(name),
                                child: ActionChip(
                                  label: Text(name),
                                  onPressed: () => _add(_quote(name)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: SlGap.xs),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _text,
                        focusNode: _focus,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        // An empty handler keeps the keyboard open for the
                        // next item.
                        onEditingComplete: () {},
                        onSubmitted: _add,
                        decoration: InputDecoration(
                          hintText: context.t(
                            'Add item, e.g. Milk x2',
                            '예: 우유 2개',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: SlGap.s),
                    TextFieldTapRegion(
                      child: ActionDot(
                        icon: Icons.add,
                        tooltip: context.t('Add', '추가'),
                        onPressed: () => _add(_text.text),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
