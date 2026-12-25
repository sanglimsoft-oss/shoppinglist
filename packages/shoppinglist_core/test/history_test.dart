import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 31);
  final old = now.subtract(const Duration(days: 120));

  ItemHistory sample() => ItemHistory()
      .record('우유', old, category: '유제품')
      .record('우유', old)
      .record('우유', old)
      .record('우동', now)
      .record('두유', now);

  List<String> names(List<Suggestion> s) => [for (final x in s) x.name];

  test('recent use outranks old frequent use', () {
    // 우유 scores 3 / 16, the others 1.
    expect(names(sample().suggest('', now)), ['두유', '우동', '우유']);
    expect(names(sample().suggest('', now, limit: 1)), ['두유']);
  });

  test('prefix before partial, and Hangul initials', () {
    expect(names(sample().suggest('우', now)), ['우동', '우유']);
    expect(names(sample().suggest('유', now)), ['두유', '우유']);
    expect(names(sample().suggest('ㅇㅇ', now)), ['우유']);
    expect(names(sample().suggest('ㄷ', now)), ['두유', '우동']);
    expect(sample().suggest('zz', now), isEmpty);
  });

  test('marks what the list already holds', () {
    final list = ShoppingList(id: 'l1', name: 'n').add('우 유');
    expect(sample().suggest('ㅇㅇ', now, inList: list).single.isInList, isTrue);
  });

  test('remembers categories', () {
    expect(sample().categoryFor('우유'), '유제품');
    expect(sample().categoryFor('유기농 우유'), '유제품');
    expect(sample().categoryFor('빵'), '');
    expect(sample().forget('우유').categoryFor('우유'), '');
  });

  test('JSON round trip and broken input', () {
    final json = sample().toJson();
    expect(ItemHistory.fromJson(json).toJson(), json);
    for (final bad in <Object?>[
      {'version': 1},
      {
        'version': 1,
        'entries': [
          {'name': 'a', 'count': 0, 'lastUsed': '2026-01-01'},
        ],
      },
      {
        'version': 1,
        'entries': [
          {'name': 'a', 'count': 1, 'lastUsed': 'soon'},
        ],
      },
    ]) {
      expect(() => ItemHistory.fromJson(bad), throwsFormatException);
    }
  });
}
