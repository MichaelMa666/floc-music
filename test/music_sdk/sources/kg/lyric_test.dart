import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kg/lyric.dart';

void main() {
  group('parseKrcLyric', () {
    test('strips the [id:\$...] head marker', () {
      final info = parseKrcLyric('[id:\$abc123]\n[100,2000]<0,300,0>hi');
      expect(info.lxlyric, startsWith('[00:00.100]'));
      expect(info.lxlyric, isNot(contains('[id:')));
    });

    test('rewrites [offsetMs,durationMs] to [mm:ss.ms]', () {
      final info = parseKrcLyric(
        '[100,2000]<0,300,0>a\n[65100,1000]<0,250,0>b',
      );
      expect(info.lyric, contains('[00:00.100]a'));
      expect(info.lyric, contains('[01:05.100]b'));
    });

    test(
      'collapses <off,dur,extra> in lxlyric and strips per-char in lyric',
      () {
        final info = parseKrcLyric('[100,2000]<0,300,0>a<300,250,0>b');
        expect(info.lxlyric, '[00:00.100]<0,300>a<300,250>b');
        expect(info.lyric, '[00:00.100]ab');
      },
    );

    test('HTML entities inside content get decoded', () {
      final info = parseKrcLyric('[100,2000]<0,300,0>A &amp; B');
      expect(info.lyric, contains('A & B'));
      expect(info.lyric, isNot(contains('&amp;')));
    });

    test('[language:...] carries translation (type=1) and romaji (type=0)', () {
      final json = jsonEncode({
        'content': [
          {
            'type': 1,
            'lyricContent': [
              ['你好'],
              ['世界'],
            ],
          },
          {
            'type': 0,
            'lyricContent': [
              ['ni hao'],
              ['shi jie'],
            ],
          },
        ],
      });
      final b64 = base64.encode(utf8.encode(json));
      final info = parseKrcLyric(
        '[language:$b64]\n'
        '[100,2000]<0,300,0>hi\n'
        '[2100,2000]<0,300,0>world',
      );
      expect(info.tlyric, '[00:00.100]你好\n[00:02.100]世界');
      expect(info.rlyric, '[00:00.100]ni hao\n[00:02.100]shi jie');
    });

    test('no [language:] block leaves tlyric/rlyric null', () {
      final info = parseKrcLyric('[100,2000]<0,300,0>hello');
      expect(info.tlyric, isNull);
      expect(info.rlyric, isNull);
    });

    test('malformed [language:] block does not crash', () {
      final info = parseKrcLyric(
        '[language:bm90SlNPTg==]\n'
        '[100,2000]<0,300,0>ok',
      );
      expect(info.lyric, '[00:00.100]ok');
      expect(info.tlyric, isNull);
      expect(info.rlyric, isNull);
    });
  });
}
