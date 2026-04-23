import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/tx/lyric.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

MusicInfo _song() => MusicInfo(
  id: MusicInfo.buildId(MusicSource.tx, 'm'),
  name: 'x',
  singer: 'y',
  source: MusicSource.tx,
  interval: const Duration(seconds: 200),
  meta: MusicInfoMetaTx(
    songId: 'mid1',
    albumName: '',
    strMediaMid: 'media',
  ),
);

String _b64(String s) => base64.encode(utf8.encode(s));

void main() {
  test('decodes base64 lyric and translation', () async {
    final dio = fakeDio(
      (_) => {
        'code': 0,
        'lyric': _b64('[00:01.00]hi\n[00:05.00]world'),
        'trans': _b64('[00:01.00]你好\n[00:05.00]世界'),
      },
    );
    final info = await TxLyric(dio).getLyric(_song());
    expect(info.lyric, contains('[00:01.00]hi'));
    expect(info.tlyric, contains('[00:01.00]你好'));
  });

  test('empty trans → tlyric is null, lyric still present', () async {
    final dio = fakeDio(
      (_) => {'code': 0, 'lyric': _b64('[00:01.00]only')},
    );
    final info = await TxLyric(dio).getLyric(_song());
    expect(info.lyric, isNotEmpty);
    expect(info.tlyric, isNull);
  });

  test('code != 0 → empty', () async {
    final dio = fakeDio((_) => {'code': -1, 'lyric': _b64('x')});
    expect((await TxLyric(dio).getLyric(_song())).lyric, isEmpty);
  });

  test('network error → empty (swallowed)', () async {
    final dio = fakeDio((_) => Exception('boom'));
    expect((await TxLyric(dio).getLyric(_song())).lyric, isEmpty);
  });

  test('decodes HTML entities after base64', () async {
    final dio = fakeDio(
      (_) => {'code': 0, 'lyric': _b64('[00:01.00]A &amp; B')},
    );
    final info = await TxLyric(dio).getLyric(_song());
    expect(info.lyric, contains('A & B'));
  });

  test('sends songmid as query param', () async {
    final adapter = FakeHttpAdapter(
      (_) => {'code': 0, 'lyric': _b64('[00:01]x')},
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await TxLyric(dio).getLyric(_song());
    expect(adapter.requests.single.uri.queryParameters['songmid'], 'mid1');
  });
}
