import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/lrc/lrc_parser.dart';

void main() {
  group('parseLrc', () {
    test('empty input yields empty list', () {
      expect(parseLrc(''), isEmpty);
    });

    test('parses [mm:ss.ms] with 2-digit centiseconds', () {
      final lines = parseLrc('[00:01.50]hi\n[00:05.20]world');
      expect(lines, [
        const LrcLine(time: Duration(milliseconds: 1500), text: 'hi'),
        const LrcLine(time: Duration(milliseconds: 5200), text: 'world'),
      ]);
    });

    test('parses [mm:ss.ms] with 3-digit milliseconds', () {
      final lines = parseLrc('[01:05.123]abc');
      expect(lines.single.time, const Duration(minutes: 1, seconds: 5, milliseconds: 123));
      expect(lines.single.text, 'abc');
    });

    test('parses [mm:ss] without subsecond', () {
      final lines = parseLrc('[02:10]xyz');
      expect(lines.single.time, const Duration(minutes: 2, seconds: 10));
    });

    test('accepts [mm:ss:ms] colon separator (wy dialect)', () {
      final lines = parseLrc('[00:05:300]bar');
      expect(lines.single.time, const Duration(seconds: 5, milliseconds: 300));
    });

    test('single-digit subsecond is interpreted as tenths', () {
      final lines = parseLrc('[00:02.5]half');
      expect(lines.single.time, const Duration(seconds: 2, milliseconds: 500));
    });

    test('multiple timestamps on one line yield multiple LrcLines', () {
      final lines = parseLrc('[00:01.00][00:05.00]repeat');
      expect(lines, hasLength(2));
      expect(lines.map((l) => l.text).toSet(), {'repeat'});
    });

    test('strips per-word tags from text', () {
      final lines = parseLrc('[00:01.00]<0,300>hi<300,250>world');
      expect(lines.single.text, 'hiworld');
    });

    test('skips header tags', () {
      final lines = parseLrc(
        '[ti:title]\n[ar:artist]\n[al:album]\n[by:foo]\n[offset:100]\n'
        '[00:01.00]real line',
      );
      expect(lines, [
        const LrcLine(time: Duration(seconds: 1), text: 'real line'),
      ]);
    });

    test('handles CRLF line endings', () {
      final lines = parseLrc('[00:01.00]a\r\n[00:02.00]b');
      expect(lines, hasLength(2));
    });

    test('tolerates trailing whitespace on lines', () {
      final lines = parseLrc('[00:01.00]   hello   \n[00:05.00] world ');
      expect(lines.map((l) => l.text).toList(), ['hello', 'world']);
    });

    test('skips blank lines', () {
      final lines = parseLrc('\n[00:01.00]a\n\n\n[00:02.00]b\n');
      expect(lines, hasLength(2));
    });

    test('skips lines without any timestamp', () {
      final lines = parseLrc('not a timestamp\n[00:01.00]yes');
      expect(lines, hasLength(1));
      expect(lines.single.text, 'yes');
    });
  });

  group('currentLrcIndex', () {
    final lines = [
      const LrcLine(time: Duration.zero, text: 'a'),
      const LrcLine(time: Duration(seconds: 5), text: 'b'),
      const LrcLine(time: Duration(seconds: 10), text: 'c'),
      const LrcLine(time: Duration(seconds: 20), text: 'd'),
    ];

    test('empty list returns -1', () {
      expect(currentLrcIndex(const [], const Duration(seconds: 5)), -1);
    });

    test('before first line returns 0 (since line 0 is at 0s)', () {
      expect(currentLrcIndex(lines, Duration.zero), 0);
    });

    test('between lines returns the later one', () {
      expect(currentLrcIndex(lines, const Duration(seconds: 4)), 0);
      expect(currentLrcIndex(lines, const Duration(seconds: 7)), 1);
      expect(currentLrcIndex(lines, const Duration(seconds: 15)), 2);
    });

    test('at or after last line returns last index', () {
      expect(currentLrcIndex(lines, const Duration(seconds: 20)), 3);
      expect(currentLrcIndex(lines, const Duration(seconds: 99)), 3);
    });

    test('before a line that starts mid-way returns -1', () {
      final later = [
        const LrcLine(time: Duration(seconds: 3), text: 'a'),
      ];
      expect(currentLrcIndex(later, const Duration(seconds: 1)), -1);
    });
  });
}
