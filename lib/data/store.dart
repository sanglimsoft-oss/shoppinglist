import 'dart:convert';
import 'dart:io';

import 'package:shoppinglist_core/shoppinglist_core.dart';

/// Everything the app keeps on the device.
class AppData {
  AppData({
    ShoppingBook? book,
    ItemHistory? history,
    this.largeText = false,
    this.groupByCategory = false,
  }) : book = book ?? ShoppingBook(),
       history = history ?? ItemHistory();

  factory AppData.decode(String text) {
    final Object? json = jsonDecode(text);
    if (json case {
      'book': final Object book,
      'history': final Object history,
    }) {
      return AppData(
        book: ShoppingBook.fromJson(book),
        history: ItemHistory.fromJson(history),
        largeText: json['largeText'] == true,
        groupByCategory: json['groupByCategory'] == true,
      );
    }
    throw const FormatException('not app data');
  }

  final ShoppingBook book;
  final ItemHistory history;
  final bool largeText;
  final bool groupByCategory;

  String encode() => jsonEncode({
    'book': book.toJson(),
    'history': history.toJson(),
    'largeText': largeText,
    'groupByCategory': groupByCategory,
  });

  AppData copyWith({
    ShoppingBook? book,
    ItemHistory? history,
    bool? largeText,
    bool? groupByCategory,
  }) => AppData(
    book: book ?? this.book,
    history: history ?? this.history,
    largeText: largeText ?? this.largeText,
    groupByCategory: groupByCategory ?? this.groupByCategory,
  );
}

abstract interface class Store {
  Future<void> save(AppData data);
}

/// Keeps [AppData] in one JSON file.
class FileStore implements Store {
  FileStore(this.file);

  final File file;
  Future<void> _last = Future.value();

  /// Reads the file. A file that cannot be read is copied aside, so that the
  /// next save does not destroy it, and [damaged] is true.
  Future<({AppData data, bool damaged})> load() async {
    if (!await file.exists()) return (data: AppData(), damaged: false);
    try {
      return (data: AppData.decode(await file.readAsString()), damaged: false);
    } on Exception {
      await file.copy('${file.path}.bak');
      return (data: AppData(), damaged: true);
    }
  }

  /// Writes are queued, and each one replaces the file in a single rename.
  @override
  Future<void> save(AppData data) {
    final text = data.encode();
    Future<void> write() async {
      final next = File('${file.path}.tmp');
      await next.writeAsString(text, flush: true);
      await next.rename(file.path);
    }

    // A failed earlier write must not stop later ones.
    return _last = _last.then((_) => write(), onError: (_) => write());
  }
}
