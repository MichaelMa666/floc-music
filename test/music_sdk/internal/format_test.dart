import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/internal/format.dart';

void main() {
  group('decodeName', () {
    test('null / empty returns empty string', () {
      expect(decodeName(null), '');
      expect(decodeName(''), '');
    });

    test('decodes the five named XML entities', () {
      expect(decodeName('A &amp; B'), 'A & B');
      expect(decodeName('&lt;b&gt;'), '<b>');
      expect(decodeName('&quot;hi&quot;'), '"hi"');
      expect(decodeName('Don&apos;t'), "Don't");
      expect(decodeName('a&nbsp;b'), 'a b');
    });

    test('decodes numeric entities (decimal + hex)', () {
      expect(decodeName('Don&#39;t'), "Don't");
      expect(decodeName('AB&#x26;CD'), 'AB&CD');
    });

    test('does not cascade (single pass, &amp; stays literal)', () {
      expect(decodeName('&amp;lt;'), '&lt;');
    });

    test('leaves unknown entities untouched', () {
      expect(decodeName('&unknown;'), '&unknown;');
    });
  });

  group('formatSingerName', () {
    test('joins list of maps by name key', () {
      final result = formatSingerName([
        {'name': '周杰伦'},
        {'name': '陶喆'},
      ]);
      expect(result, '周杰伦、陶喆');
    });

    test('skips missing / empty names', () {
      final result = formatSingerName([
        {'name': '周杰伦'},
        {'name': ''},
        {'name': null},
        {'name': '陶喆'},
      ]);
      expect(result, '周杰伦、陶喆');
    });

    test('honors custom join separator', () {
      final result = formatSingerName(
        [
          {'name': 'a'},
          {'name': 'b'},
        ],
        join: '/',
      );
      expect(result, 'a/b');
    });

    test('honors custom name key', () {
      final result = formatSingerName(
        [
          {'author': 'x'},
          {'author': 'y'},
        ],
        nameKey: 'author',
      );
      expect(result, 'x、y');
    });

    test('coerces scalar string and decodes entities', () {
      expect(formatSingerName('周杰伦&amp;陶喆'), '周杰伦&陶喆');
    });

    test('returns empty for null / non-list scalar null', () {
      expect(formatSingerName(null), '');
    });
  });

  group('sizeFormate', () {
    test('null or zero returns "0 B"', () {
      expect(sizeFormate(null), '0 B');
      expect(sizeFormate(0), '0 B');
    });

    test('scales through B / KB / MB / GB', () {
      expect(sizeFormate(512), '512.00 B');
      expect(sizeFormate(1024), '1.00 KB');
      expect(sizeFormate(1536), '1.50 KB');
      expect(sizeFormate(1024 * 1024), '1.00 MB');
      expect(sizeFormate(1024 * 1024 * 1024), '1.00 GB');
    });

    test('rounds to two decimals like lx', () {
      expect(sizeFormate(3.56 * 1024 * 1024), '3.56 MB');
    });
  });

  group('durationFromSeconds', () {
    test('null or non-positive returns null', () {
      expect(durationFromSeconds(null), isNull);
      expect(durationFromSeconds(0), isNull);
      expect(durationFromSeconds(-5), isNull);
    });

    test('numeric seconds', () {
      expect(durationFromSeconds(224), const Duration(seconds: 224));
      expect(durationFromSeconds(180.9), const Duration(seconds: 180));
    });

    test('parses numeric string', () {
      expect(durationFromSeconds('180'), const Duration(seconds: 180));
    });

    test('ignores unparseable string', () {
      expect(durationFromSeconds('abc'), isNull);
    });
  });
}
