import 'dart:math';

import 'list.dart';
import 'text.dart';

/// What is remembered about one item name.
class HistoryEntry {
  /// Creates an entry.
  const HistoryEntry({
    required this.name,
    required this.count,
    required this.lastUsed,
    this.category = '',
  });

  /// Latest spelling.
  final String name;

  /// Times used.
  final int count;

  /// Time of the latest use.
  final DateTime lastUsed;

  /// The category the user last chose, or empty.
  final String category;

  /// JSON form of the entry.
  Map<String, Object?> toJson() => {
        'name': name,
        'count': count,
        'lastUsed': lastUsed.toUtc().toIso8601String(),
        if (category.isNotEmpty) 'category': category,
      };
}

/// One autocomplete proposal.
class Suggestion {
  /// Creates a proposal.
  const Suggestion({
    required this.name,
    required this.category,
    required this.isInList,
  });

  /// Proposed item name.
  final String name;

  /// Remembered category, or empty.
  final String category;

  /// Whether the given list already holds it.
  final bool isInList;
}

/// Names used before, for autocomplete and category recall.
class ItemHistory {
  /// An empty history.
  ItemHistory() : this._(const {});

  ItemHistory._(Map<String, HistoryEntry> entries)
      : _entries = Map.unmodifiable(entries);

  /// Reads a history written by [toJson]; throws [FormatException] if broken.
  factory ItemHistory.fromJson(Object? json) {
    if (json case {'version': 1, 'entries': final List<Object?> list}) {
      final entries = <String, HistoryEntry>{};
      for (final raw in list) {
        if (raw
            case {
              'name': final String name,
              'count': final int count,
              'lastUsed': final String used,
            }) {
          final time = DateTime.tryParse(used);
          final category = raw['category'] ?? '';
          final key = normalizeName(name);
          if (time != null && category is String && count > 0 && key != '') {
            entries[key] = HistoryEntry(
              name: tidy(name),
              count: count,
              lastUsed: time,
              category: tidy(category),
            );
            continue;
          }
        }
        throw const FormatException('invalid history entry');
      }
      return ItemHistory._(entries);
    }
    throw const FormatException('not a version 1 history');
  }

  final Map<String, HistoryEntry> _entries;

  /// Everything remembered.
  Iterable<HistoryEntry> get entries => _entries.values;

  /// Notes one use of [name] at [now]; an empty category keeps the old one.
  ItemHistory record(String name, DateTime now, {String category = ''}) {
    final key = normalizeName(name);
    if (key.isEmpty) throw ArgumentError.value(name, 'name');
    final old = _entries[key];
    final chosen = tidy(category);
    return ItemHistory._({
      ..._entries,
      key: HistoryEntry(
        name: tidy(name),
        count: (old?.count ?? 0) + 1,
        lastUsed: now,
        category: chosen.isEmpty ? old?.category ?? '' : chosen,
      ),
    });
  }

  /// Replaces the remembered category of a known [name] without counting a
  /// use; an empty [category] clears it.
  ItemHistory setCategory(String name, String category) {
    final key = normalizeName(name);
    final old = _entries[key];
    if (old == null) return this;
    return ItemHistory._({
      ..._entries,
      key: HistoryEntry(
        name: old.name,
        count: old.count,
        lastUsed: old.lastUsed,
        category: tidy(category),
      ),
    });
  }

  /// Drops [name] from the history.
  ItemHistory forget(String name) =>
      ItemHistory._(Map.of(_entries)..remove(normalizeName(name)));

  /// The category chosen for [name] before.
  ///
  /// Falls back to the longest known name of two letters or more contained in
  /// [name]. Returns an empty string if nothing fits.
  String categoryFor(String name) {
    final key = normalizeName(name);
    final exact = _entries[key]?.category ?? '';
    if (exact.isNotEmpty) return exact;
    var best = '';
    var length = 1;
    for (final MapEntry(key: known, value: entry) in _entries.entries) {
      if (entry.category.isNotEmpty &&
          known.length > length &&
          key.contains(known)) {
        best = entry.category;
        length = known.length;
      }
    }
    return best;
  }

  /// Proposals for [query], prefix matches first.
  ///
  /// Within each group, use counts are halved for every 30 days of age. An
  /// empty query lists everything by that score.
  List<Suggestion> suggest(
    String query,
    DateTime now, {
    ShoppingList? inList,
    int limit = 8,
  }) {
    if (limit < 0) throw ArgumentError.value(limit, 'limit');
    final held = {
      for (final item in inList?.items ?? const []) normalizeName(item.name),
    };
    double score(HistoryEntry e) {
      final days = max(0, now.difference(e.lastUsed).inHours) / 24;
      return e.count * pow(0.5, days / 30).toDouble();
    }

    final found = <({HistoryEntry entry, int group, double score})>[];
    for (final entry in _entries.values) {
      final position = matchPosition(entry.name, query);
      if (position < 0) continue;
      found.add((
        entry: entry,
        group: position == 0 ? 0 : 1,
        score: score(entry),
      ));
    }
    found.sort((a, b) {
      if (a.group != b.group) return a.group - b.group;
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.entry.name.compareTo(b.entry.name);
    });
    return [
      for (final f in found.take(limit))
        Suggestion(
          name: f.entry.name,
          category: f.entry.category,
          isInList:
              held.isNotEmpty && held.contains(normalizeName(f.entry.name)),
        ),
    ];
  }

  /// JSON form of the history.
  Map<String, Object?> toJson() => {
        'version': 1,
        'entries': [for (final e in _entries.values) e.toJson()],
      };
}
