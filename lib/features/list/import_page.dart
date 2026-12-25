import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

import '../../core/strings.dart';

/// Takes pasted text and returns it when the user adds it.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || !mounted) return;
    setState(() => _text.text = text);
  }

  @override
  Widget build(BuildContext context) {
    final count = parseItems(_text.text).length;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Add from text', '글에서 추가'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.t(
              'One item per line, or separated by commas.',
              '한 줄에 하나씩, 또는 쉼표로 구분해 적으세요.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _paste,
            icon: const Icon(Icons.content_paste),
            label: Text(context.t('Paste', '붙여넣기')),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            12 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: FilledButton(
            onPressed: count == 0
                ? null
                : () => Navigator.pop(context, _text.text),
            child: Text(context.t('Add items: $count', '$count개 추가')),
          ),
        ),
      ),
    );
  }
}
