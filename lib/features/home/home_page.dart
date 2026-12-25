import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import '../../core/app_info.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../dialogs.dart';
import '../list/list_page.dart';
import '../settings/settings_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, this.damaged = false});

  final bool damaged;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    if (!widget.damaged) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _say(
        context.t(
          'Saved lists could not be read. A backup copy was kept.',
          '저장된 목록을 읽지 못했습니다. 원본은 따로 보관했습니다.',
        ),
      );
    });
  }

  void _say(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _open(String listId) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ListPage(listId: listId)));

  Future<void> _add() async {
    final name = await askName(context, title: context.t('New list', '새 목록'));
    if (name == null || !mounted) return;
    _open(ref.read(dataProvider.notifier).addList(name));
  }

  Future<void> _rename(ShoppingList list) async {
    final name = await askName(
      context,
      title: context.t('Rename list', '이름 바꾸기'),
      initial: list.name,
    );
    if (name != null) {
      ref.read(dataProvider.notifier).renameList(list.id, name);
    }
  }

  Future<void> _delete(ShoppingList list) async {
    final yes = await confirm(
      context,
      title: context.t('Delete "${list.name}"?', '"${list.name}" 목록을 삭제할까요?'),
      action: context.t('Delete', '삭제'),
    );
    if (yes) ref.read(dataProvider.notifier).removeList(list.id);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(saveFailedProvider, (_, failed) {
      if (failed && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _say(context.t('Could not save.', '저장하지 못했습니다.'));
      }
    });
    final lists = ref.watch(dataProvider.select((d) => d.book.lists));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(AppInfo.nameEn, AppInfo.nameKo)),
        actions: [
          IconButton(
            tooltip: context.t('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: lists.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.t(
                    'No lists yet.\nMake one for each store you visit.',
                    '아직 목록이 없습니다.\n가게별로 목록을 만들어 보세요.',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: lists.length,
              onReorderItem: ref.read(dataProvider.notifier).moveList,
              itemBuilder: (context, index) {
                final list = lists[index];
                final left = list.items.where((i) => !i.isChecked).length;
                final total = list.items.length;
                return Padding(
                  key: ValueKey(list.id),
                  padding: const EdgeInsets.fromLTRB(
                    SlGap.m,
                    SlGap.s,
                    SlGap.m,
                    0,
                  ),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: SlGap.m,
                        top: SlGap.s,
                        bottom: SlGap.s,
                      ),
                      title: Text(list.name),
                      subtitle: Text(
                        context.t(
                          '$left of $total left',
                          '남은 항목 $left / $total',
                        ),
                      ),
                      onTap: () => _open(list.id),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PopupMenuButton<void>(
                            tooltip: context.t('List options', '목록 메뉴'),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                onTap: () => _rename(list),
                                child: Text(context.t('Rename', '이름 바꾸기')),
                              ),
                              PopupMenuItem(
                                onTap: () => _delete(list),
                                child: Text(context.t('Delete', '삭제')),
                              ),
                            ],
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
                );
              },
            ),
      bottomNavigationBar: ActionDock(
        action: ActionDot(
          icon: Icons.add,
          tooltip: context.t('New list', '새 목록'),
          onPressed: _add,
        ),
        title: context.t('New list', '새 목록'),
        onTap: _add,
      ),
    );
  }
}
