import 'package:shoppinglist_core/shoppinglist_core.dart';
import 'package:test/test.dart';

(String, double?, String) read(String line) {
  final item = parseItems(line).single;
  return (item.name, item.amount, item.unit);
}

void main() {
  test('clear quantities', () {
    expect(read('우유 2개'), ('우유', 2, '개'));
    expect(read('우유2개'), ('우유', 2, '개'));
    expect(read('2x milk'), ('milk', 2, ''));
    expect(read('양파 1.5kg'), ('양파', 1.5, 'kg'));
    expect(read('eggs x12'), ('eggs', 12, ''));
    expect(read('1,000ml 주스'), ('주스', 1000, 'ml'));
    expect(read('소고기 200g 2팩'), ('소고기 200g', 2, '팩'));
  });

  test('ambiguous text stays in the name', () {
    for (final line in [
      '아이폰 15',
      '12 eggs',
      '7 Up',
      '2% milk',
      '5G router',
      '사과 2-3개',
      '수박 1/2개',
      '2x4 lumber',
      '우유 0개',
    ]) {
      expect(read(line), (line, null, ''), reason: line);
    }
  });

  test('markers and check marks', () {
    final items = parseItems('- [ ] 빵\n- [x] 잼\n✓ 계란\n1. 두부\n2)김\n• 파');
    expect(items.map((i) => i.name), ['빵', '잼', '계란', '두부', '김', '파']);
    expect(
      items.map((i) => i.isChecked),
      [false, true, true, false, false, false],
    );
  });

  test('commas, memos, headings and empty lines', () {
    final items = parseItems(
      '# 과일\r\n\n사과(작은 것, 5), 배 // 선물용, 큰 것\n- \n,,',
    );
    expect(items.map((i) => i.name), ['사과(작은 것, 5)', '배']);
    expect(items.map((i) => i.memo), ['', '선물용, 큰 것']);
    expect(items.map((i) => i.category), ['과일', '과일']);
  });

  test('quotes keep the name', () {
    expect(read('"a, b x2"'), ('a, b x2', null, ''));
    expect(read(r'"say \"hi\"" 3개'), ('say "hi"', 3, '개'));
    expect(parseItems('"open, two').map((i) => i.name), ['"open', 'two']);
  });
}
