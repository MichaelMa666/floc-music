import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/wy/lyric.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

MusicInfo _song() => MusicInfo(
  id: MusicInfo.buildId(MusicSource.wy, 'm'),
  name: 'x',
  singer: 'y',
  source: MusicSource.wy,
  interval: const Duration(seconds: 200),
  meta: const MusicInfoMetaOnline(songId: '12345', albumName: ''),
);

void main() {
  test('code=200 + lrc.lyric → returns lyric', () async {
    final dio = fakeDio(
      (_) => {
        'code': 200,
        'lrc': {'lyric': '[00:01.00]hi'},
      },
    );
    expect(
      (await WyLyric(dio).getLyric(_song())).lyric,
      contains('[00:01.00]hi'),
    );
  });

  test('populates tlyric + rlyric when present', () async {
    final dio = fakeDio(
      (_) => {
        'code': 200,
        'lrc': {'lyric': '[00:01.00]hi'},
        'tlyric': {'lyric': '[00:01.00]你好'},
        'romalrc': {'lyric': '[00:01.00]nihao'},
      },
    );
    final info = await WyLyric(dio).getLyric(_song());
    expect(info.tlyric, contains('[00:01.00]你好'));
    expect(info.rlyric, contains('[00:01.00]nihao'));
  });

  test('empty lyric yields LyricInfo.empty', () async {
    final dio = fakeDio(
      (_) => {
        'code': 200,
        'lrc': {'lyric': ''},
      },
    );
    expect((await WyLyric(dio).getLyric(_song())).lyric, isEmpty);
  });

  test('fixTimeLabel: [mm:ss:ms] → [mm:ss.ms]', () async {
    final dio = fakeDio(
      (_) => {
        'code': 200,
        'lrc': {'lyric': '[00:01:500]hi'},
      },
    );
    final info = await WyLyric(dio).getLyric(_song());
    expect(info.lyric, contains('[00:01.500]'));
    expect(info.lyric, isNot(contains('[00:01:500]')));
  });

  test('network error returns empty', () async {
    final dio = fakeDio((_) => Exception('down'));
    expect((await WyLyric(dio).getLyric(_song())).lyric, isEmpty);
  });

  test(
    'GETs the public lyric endpoint with song id and all lyric variants',
    () async {
      final adapter = FakeHttpAdapter(
        (_) => {
          'code': 200,
          'lrc': {'lyric': '[00:01]x'},
        },
      );
      final dio = fakeDio((_) => null);
      dio.httpClientAdapter = adapter;
      await WyLyric(dio).getLyric(_song());
      final req = adapter.requests.single;
      expect(req.method, 'GET');
      expect(req.uri.path, '/api/song/lyric');
      expect(req.uri.queryParameters['id'], '12345');
      expect(req.uri.queryParameters['lv'], '-1');
      expect(req.uri.queryParameters['tv'], '-1');
      expect(req.uri.queryParameters['rv'], '-1');
    },
  );
}
