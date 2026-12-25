import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoppinglist/app.dart';
import 'package:shoppinglist/data/providers.dart';
import 'package:shoppinglist/data/store.dart';
import 'package:shoppinglist/features/list/list_page.dart';
import 'package:shoppinglist_core/shoppinglist_core.dart';

class _MemoryStore implements Store {
  AppData? saved;

  @override
  Future<void> save(AppData data) async => saved = data;
}

Future<_MemoryStore> _pump(
  WidgetTester tester, {
  AppData? data,
  Locale locale = const Locale('en'),
  Size size = const Size(360, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = _MemoryStore();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        if (data != null) initialDataProvider.overrideWithValue(data),
      ],
      child: App(locale: locale),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

AppData _data({bool largeText = false, bool grouped = false}) => AppData(
  book: ShoppingBook([
    ShoppingList(
      id: 'l1',
      name: 'A very long list name for the market around the corner',
      items: [
        Item(
          id: 'i1',
          name: 'Extra long whole grain bread with seeds and raisins',
          amount: 2,
          unit: 'packs',
          memo: 'the one from the bakery next to the station, not sliced',
          category: '아주 긴 분류 이름 빵과 과자와 간식 코너',
        ),
        Item(id: 'i2', name: '우유', isChecked: true),
      ],
    ),
  ]),
  largeText: largeText,
  groupByCategory: grouped,
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('make a list, add, check, clear and undo', (tester) async {
    final store = await _pump(tester);
    await tester.tap(find.text('New list'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Market');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await _type(tester, 'Milk x2');
    expect(store.saved!.book.lists.single.items.single.amount, 2);

    await tester.tap(find.text('Milk'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items.single.isChecked, isTrue);

    await tester.tap(find.text('Clear checked (1)'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items, hasLength(1));
  });

  testWidgets('a past item is offered after two letters', (tester) async {
    final history = ItemHistory().record('Banana', DateTime(2026));
    final store = await _pump(
      tester,
      data: AppData(book: ShoppingBook().addList('Market'), history: history),
    );
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ba');
    await tester.pump();
    await tester.tap(find.widgetWithText(ActionChip, 'Banana'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items.single.name, 'Banana');
  });

  testWidgets('pasted text becomes items', (tester) async {
    final store = await _pump(
      tester,
      data: AppData(book: ShoppingBook().addList('Market')),
    );
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('List options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add from text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '- eggs\n- rice 2kg');
    await tester.pump();
    await tester.tap(find.text('Add items: 2'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items, hasLength(2));
  });

  for (final locale in const [Locale('en'), Locale('ko')]) {
    for (final grouped in [false, true]) {
      testWidgets('no overflow on a small screen, $locale, grouped $grouped', (
        tester,
      ) async {
        await _pump(
          tester,
          locale: locale,
          data: _data(largeText: true, grouped: grouped),
        );
        await tester.tap(find.textContaining('A very long'));
        await tester.pumpAndSettle();
        expect(find.byType(ListPage), findsOneWidget);
        await tester.tap(find.byIcon(Icons.edit_outlined).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a note does not add to the quantity', (tester) async {
    final store = await _pump(
      tester,
      data: AppData(book: ShoppingBook().addList('Market')),
    );
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await _type(tester, 'Milk x2');
    await _type(tester, 'Milk // low fat');
    final item = store.saved!.book.lists.single.items.single;
    expect(item.amount, 2);
    expect(item.memo, 'low fat');
  });

  testWidgets('a thousands comma in the quantity', (tester) async {
    final store = await _pump(
      tester,
      data: AppData(book: ShoppingBook().addList('Market')),
    );
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await _type(tester, 'Flour');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Quantity'), '1,000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.saved!.book.lists.single.items.single.amount, 1000);
  });

  testWidgets('landscape with the keyboard open does not overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      data: _data(largeText: true),
      size: const Size(640, 360),
    );
    await tester.tap(find.textContaining('A very long'));
    await tester.pumpAndSettle();
    // The keyboard comes up on the list page.
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.showKeyboard(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('the file keeps the data and a broken file is kept aside', () async {
    final directory = await Directory.systemTemp.createTemp('shopping');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/shopping.json');
    final store = FileStore(file);
    await store.save(_data());
    final loaded = await store.load();
    expect(loaded.damaged, isFalse);
    expect(loaded.data.book.lists.single.items, hasLength(2));

    await file.writeAsString('{broken');
    expect((await store.load()).damaged, isTrue);
    expect(await File('${file.path}.bak').readAsString(), '{broken');
  });
}
