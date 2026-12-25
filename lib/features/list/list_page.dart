import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import '../../core/strings.dart';
import '../../data/providers.dart';
import '../dialogs.dart';
import 'import_page.dart';
import 'input_bar.dart';
import 'item_dialog.dart';

/// A category header ([item] is null) or an item row.
typedef _Row = ({String category, Item? item});

/// Units written as English words, which read better after a space.
final _spelled = RegExp(r'^(packs?|cans?|bottles?|box(es)?|bags?|pcs)$');

class ListPage extends ConsumerStatefulWidget {
  const ListPage({super.key, required this.listId});

  final String listId;

  @override
  ConsumerState<ListPage> createState() => _ListPageState();
}

class _ListPageState extends ConsumerState<ListPage> {
  /// Messages show above the input bar, so typing can go on.
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  String get listId => widget.listId;

  void _say(String message, {SnackBarAction? action}) {
    _messenger.currentState
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
          persist: false,
          action: action,
        ),
      );
  }

  void _offerUndo(ClearedItems removed, String message) {
    if (removed.isEmpty) return;
    final notifier = ref.read(dataProvider.notifier);
    _say(
      message,
      action: SnackBarAction(
        label: context.t('Undo', '되돌리기'),
        onPressed: () => notifier.restore(listId, removed),
      ),
    );
  }

  Future<void> _menu(_Action action, ShoppingList list) async {
    final notifier = ref.read(dataProvider.notifier);
    switch (action) {
      case _Action.share:
        final box = context.findRenderObject() as RenderBox?;
        final origin = box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size;
        final failed = context.t(
          'Could not open sharing. Use "Copy as text".',
          '공유를 열지 못했습니다. 「텍스트 복사」를 사용하세요.',
        );
        try {
          await ref.read(shareProvider)(shareText(list), origin);
        } on Exception {
          _say(failed);
        }
      case _Action.copy:
        final done = context.t('Copied.', '복사했습니다.');
        await Clipboard.setData(ClipboardData(text: shareText(list)));
        _say(done);
      case _Action.import:
        final text = await Navigator.of(
          context,
        ).push(MaterialPageRoute<String>(builder: (_) => const ImportPage()));
        if (text == null || !mounted) return;
        final count = notifier.importText(listId, text);
        _say(context.t('Items added: $count', '$count개를 추가했습니다.'));
      case _Action.group:
        notifier.setGroupByCategory(!ref.read(dataProvider).groupByCategory);
      case _Action.uncheck:
        final ids = {
          for (final i in list.items)
            if (i.isChecked) i.id,
        };
        final message = context.t(
          'Items unchecked: ${ids.length}',
          '${ids.length}개의 체크를 풀었습니다.',
        );
        final undo = context.t('Undo', '되돌리기');
        notifier.edit(listId, (l) => l.uncheckAll());
        _say(
          message,
          action: SnackBarAction(
            label: undo,
            onPressed: () => notifier.edit(listId, (l) => l.checkAll(ids)),
          ),
        );
      case _Action.merge:
        notifier.edit(listId, (l) => l.mergeDuplicates());
      case _Action.rename:
        final name = await askName(
          context,
          title: context.t('Rename list', '이름 바꾸기'),
          initial: list.name,
        );
        if (name != null) notifier.renameList(listId, name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(
      dataProvider.select(
        (d) => d.book.lists.where((l) => l.id == listId).firstOrNull,
      ),
    );
    final grouped = ref.watch(dataProvider.select((d) => d.groupByCategory));
    ref.listen(saveFailedProvider, (_, failed) {
      if (failed && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _say(context.t('Could not save.', '저장하지 못했습니다.'));
      }
    });
    if (list == null) return Scaffold(appBar: AppBar());
    final rows = <_Row>[
      if (grouped)
        for (final MapEntry(key: category, value: items)
            in list.byCategory().entries) ...[
          (category: category, item: null),
          for (final item in items) (category: category, item: item),
        ]
      else
        for (final item in list.items) (category: item.category, item: item),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(list.name),
        actions: [
          PopupMenuButton<_Action>(
            tooltip: context.t('List options', '목록 메뉴'),
            onSelected: (a) => unawaited(_menu(a, list)),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _Action.share,
                enabled: list.items.isNotEmpty,
                child: Text(context.t('Share', '공유')),
              ),
              PopupMenuItem(
                value: _Action.copy,
                enabled: list.items.isNotEmpty,
                child: Text(context.t('Copy as text', '텍스트 복사')),
              ),
              PopupMenuItem(
                value: _Action.import,
                child: Text(context.t('Add from text', '글에서 추가')),
              ),
              CheckedPopupMenuItem(
                value: _Action.group,
                checked: grouped,
                child: Text(context.t('Group by category', '분류별 묶기')),
              ),
              PopupMenuItem(
                value: _Action.uncheck,
                enabled: list.items.any((i) => i.isChecked),
                child: Text(context.t('Uncheck all', '모두 체크 해제')),
              ),
              PopupMenuItem(
                value: _Action.merge,
                enabled: list.items.length > 1,
                child: Text(context.t('Merge duplicates', '같은 품목 합치기')),
              ),
              PopupMenuItem(
                value: _Action.rename,
                child: Text(context.t('Rename list', '이름 바꾸기')),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (_, constraints) => Column(
          children: [
            Expanded(
              child: ScaffoldMessenger(
                key: _messenger,
                child: Scaffold(
                  body: rows.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              context.t(
                                'Type below to add an item.',
                                '아래 입력칸에서 품목을 추가하세요.',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ReorderableListView.builder(
                          buildDefaultDragHandles: false,
                          itemCount: rows.length,
                          onReorderItem: (from, to) =>
                              _reorder(rows, grouped, from, to),
                          itemBuilder: (context, index) =>
                              _buildRow(context, rows[index], index, grouped),
                        ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight),
              child: InputBar(
                listId: listId,
                onMessage: _say,
                onClearChecked: () {
                  final removed = ref
                      .read(dataProvider.notifier)
                      .clearChecked(listId);
                  final count = removed.entries.length;
                  _offerUndo(
                    removed,
                    context.t('Items cleared: $count', '$count개를 지웠습니다.'),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// In the grouped view an item dropped under another header joins that
  /// category.
  void _reorder(List<_Row> rows, bool grouped, int from, int to) {
    final notifier = ref.read(dataProvider.notifier);
    if (!grouped) {
      notifier.edit(listId, (l) => l.move(from, to));
      return;
    }
    final moved = List.of(rows);
    final row = moved.removeAt(from);
    final item = row.item;
    if (item == null) return;
    moved.insert(to, row);
    // Above the first header counts as the first group.
    var category = moved.firstWhere((r) => r.item == null).category;
    for (final r in moved.take(to)) {
      if (r.item == null) category = r.category;
    }
    final changed = item.copyWith(category: category);
    notifier.edit(
      listId,
      (l) => l.copyWith(
        items: [
          for (final r in moved)
            if (r.item case final i?) i.id == changed.id ? changed : i,
        ],
      ),
    );
    if (category != item.category) notifier.saveItem(listId, changed);
  }

  Widget _buildRow(BuildContext context, _Row row, int index, bool grouped) {
    final item = row.item;
    final theme = Theme.of(context);
    if (item == null) {
      return Padding(
        key: ValueKey('header:${row.category}'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            row.category.isEmpty
                ? context.t('No category', '분류 없음')
                : row.category,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    final notifier = ref.read(dataProvider.notifier);
    final amount = item.amount;
    final detail = [
      if (amount != null)
        item.unit.isEmpty
            ? '×${formatAmount(amount)}'
            : '${formatAmount(amount)}${_spelled.hasMatch(item.unit) ? ' ' : ''}'
                  '${item.unit}',
      if (item.memo.isNotEmpty) item.memo,
    ].join(' · ');
    return Dismissible(
      key: ValueKey('item:${item.id}'),
      background: ColoredBox(color: theme.colorScheme.errorContainer),
      onDismissed: (_) {
        final removed = notifier.removeItem(listId, item.id);
        _offerUndo(
          removed,
          context.t('Deleted "${item.name}"', '"${item.name}" 삭제'),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(SlGap.m, 0, SlGap.m, SlGap.xs),
        child: Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: slCorners,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: SlGap.xs),
            horizontalTitleGap: SlGap.xs,
            leading: Checkbox(
              shape: const CircleBorder(),
              value: item.isChecked,
              semanticLabel: item.name,
              onChanged: (_) => notifier.edit(listId, (l) => l.toggle(item.id)),
            ),
            title: Text(
              item.name,
              style: item.isChecked
                  ? TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: theme.colorScheme.outline,
                    )
                  : null,
            ),
            subtitle: detail.isEmpty ? null : Text(detail),
            onTap: () => notifier.edit(listId, (l) => l.toggle(item.id)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: context.t('Edit', '수정'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => editItem(context, ref, listId, item),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      Icons.drag_handle,
                      semanticLabel: context.t('Reorder', '순서 바꾸기'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _Action { share, copy, import, group, uncheck, merge, rename }
