import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kw/lyric.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

MusicInfo _song() => MusicInfo(
  id: MusicInfo.buildId(MusicSource.kw, '42'),
  name: 'x',
  singer: 'y',
  source: MusicSource.kw,
  interval: const Duration(seconds: 200),
  meta: const MusicInfoMetaOnline(songId: '42', albumName: ''),
);

void main() {
  test('converts {time, lineLyric} list into LRC lines', () async {
    final dio = fakeDio(
      (_) => {
        'data': {
          'lrclist': [
            {'time': '1.500', 'lineLyric': 'hello'},
            {'time': '5.200', 'lineLyric': 'world'},
          ],
        },
      },
    );
    final lrc = (await KwLyric(dio).getLyric(_song())).lyric;
    expect(lrc, contains('[00:01.500]hello'));
    expect(lrc, contains('[00:05.200]world'));
  });

  test('accepts numeric time field', () async {
    final dio = fakeDio(
      (_) => {
        'data': {
          'lrclist': [
            {'time': 65.1, 'lineLyric': 'a'},
          ],
        },
      },
    );
    expect((await KwLyric(dio).getLyric(_song())).lyric, contains('[01:05.100]'));
  });

  test('decodes HTML entities in lineLyric', () async {
    final dio = fakeDio(
      (_) => {
        'data': {
          'lrclist': [
            {'time': '1.0', 'lineLyric': 'A &amp; B'},
          ],
        },
      },
    );
    expect((await KwLyric(dio).getLyric(_song())).lyric, contains('A & B'));
  });

  test('empty lrclist yields empty', () async {
    final dio = fakeDio((_) => {'data': {'lrclist': []}});
    expect((await KwLyric(dio).getLyric(_song())).lyric, isEmpty);
  });

  test('network error returns empty', () async {
    final dio = fakeDio((_) => Exception('x'));
    expect((await KwLyric(dio).getLyric(_song())).lyric, isEmpty);
  });
}
