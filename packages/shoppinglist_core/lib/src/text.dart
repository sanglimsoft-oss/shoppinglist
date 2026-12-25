const String _initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';

const int _firstSyllable = 0xAC00;
const int _lastSyllable = 0xD7A3;

/// Trims [text] and turns every run of white space into one space.
String tidy(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The key under which two spellings count as the same item.
///
/// Ignores case and spaces, and joins decomposed Hangul into syllables.
String normalizeName(String name) =>
    _composeHangul(name.replaceAll(RegExp(r'\s+'), '').toLowerCase());

// Text copied from some file systems arrives as separate Hangul jamo.
String _composeHangul(String text) {
  final out = <int>[];
  for (final unit in text.runes) {
    final last = out.isEmpty ? 0 : out.last;
    if (last >= 0x1100 && last <= 0x1112 && unit >= 0x1161 && unit <= 0x1175) {
      out.last = _firstSyllable + ((last - 0x1100) * 21 + unit - 0x1161) * 28;
    } else if (last >= _firstSyllable &&
        last <= _lastSyllable &&
        (last - _firstSyllable) % 28 == 0 &&
        unit >= 0x11A8 &&
        unit <= 0x11C2) {
      out.last = last + unit - 0x11A7;
    } else {
      out.add(unit);
    }
  }
  return String.fromCharCodes(out);
}

String _initialOf(String char) {
  final code = char.codeUnitAt(0);
  if (code < _firstSyllable || code > _lastSyllable) return char;
  return _initials[(code - _firstSyllable) ~/ 588];
}

/// Where [query] first matches in [name], or -1.
///
/// Both are normalized first. A lone Hangul consonant in the query matches any
/// syllable starting with it, so `ㅇㅇ` finds `우유`.
int matchPosition(String name, String query) {
  final target = normalizeName(name);
  final wanted = normalizeName(query);
  for (var start = 0; start + wanted.length <= target.length; start++) {
    var i = 0;
    while (i < wanted.length) {
      final char = target[start + i];
      final q = wanted[i];
      if (q != char && !(_initials.contains(q) && _initialOf(char) == q)) break;
      i++;
    }
    if (i == wanted.length) return start;
  }
  return -1;
}
