# Shopping List

Open-source app by SanglimSoft for iOS and Android. 한국어 이름: 장보기 목록

A small offline shopping list. No accounts, no ads, no analytics. English and Korean.

| Lists | Shopping | Adding |
|---|---|---|
| <img src="docs/home.png" width="240" alt="Shopping lists with the items left"> | <img src="docs/list.png" width="240" alt="Items grouped by category, some checked"> | <img src="docs/add.png" width="240" alt="Suggestions while typing an item"> |

## Features

- Several lists (one per store), reordered by dragging
- Autocomplete from what you bought before, most used first (type Korean initial consonants too)
- Quantity, unit, note and category per item; optional grouping by category
- Tap to check, clear checked items at once or uncheck all to reuse the list, undo
- Share or copy a list as text; add items from pasted text
- Large text mode, input at the bottom for one-handed use, light and dark
- Everything is stored on the device

- `lib/` — the Flutter app
- `packages/shoppinglist_core/` — the logic, in pure Dart

## Build

```sh
flutter pub get
flutter run
```

## License

Apache-2.0. The SanglimSoft name, the app name and the icons are not included; see `NOTICE`.
