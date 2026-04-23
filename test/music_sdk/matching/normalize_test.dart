import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/matching/normalize.dart';

void main() {
  group('filterStr', () {
    test('null / non-string coerces to empty', () {
      expect(filterStr(null), '');
      expect(filterStr(123), '123');
    });

    test('strips the lx punctuation set and lowercases', () {
      expect(filterStr("Hello, World!"), 'helloworld');
      expect(filterStr('A & B'), 'ab');
      expect(filterStr("won't say"), 'wontsay');
      expect(filterStr('foo (live)'), 'foolive');
      expect(filterStr('a/b|c\\d'), 'abc\\d'); // backslash is NOT stripped
      expect(filterStr('(（）)'), '');
      expect(filterStr('、.,，<>~`[]!！'), '');
    });

    test('preserves CJK and alphanumerics', () {
      expect(filterStr('周杰伦 (蔡依林) 日不落 123'), '周杰伦蔡依林日不落123');
    });
  });

  group('sortSingers', () {
    test('null / empty returns empty string', () {
      expect(sortSingers(null), '');
      expect(sortSingers(''), '');
    });

    test('no separator returns input unchanged', () {
      expect(sortSingers('周杰伦'), '周杰伦');
    });

    test('sorts on 、 and rejoins', () {
      expect(sortSingers('周杰伦、陶喆'), '周杰伦、陶喆');
      expect(sortSingers('陶喆、周杰伦'), '周杰伦、陶喆');
    });

    test('handles & ; ； / , ， | as splitters', () {
      expect(sortSingers('A&B'), 'A、B');
      expect(sortSingers('B;A'), 'A、B');
      expect(sortSingers('B；A'), 'A、B');
      expect(sortSingers('B/A'), 'A、B');
      expect(sortSingers('B,A'), 'A、B');
      expect(sortSingers('B，A'), 'A、B');
      expect(sortSingers('B|A'), 'A、B');
    });

    test('canonicalizes so "陶喆&周杰伦" == "周杰伦、陶喆"', () {
      expect(sortSingers('陶喆&周杰伦'), sortSingers('周杰伦、陶喆'));
    });
  });
}
