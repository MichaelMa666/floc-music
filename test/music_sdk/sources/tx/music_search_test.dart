import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/tx/music_search.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

Map<String, dynamic> _row({
  String mid = 'smid1',
  int id = 12345,
  String name = '歌名',
  String? titleExtra,
  List<Map<String, dynamic>> singers = const [
    {'name': '周杰伦', 'mid': 'singer_mid'},
  ],
  String albumName = '专辑',
  String albumMid = 'albMid',
  int interval = 224,
  String mediaMid = 'media1',
  int size128 = 3500000,
  int size320 = 8000000,
  int sizeFlac = 28000000,
  int sizeHires = 0,
}) {
  return {
    'mid': mid,
    'id': id,
    'name': name,
    if (titleExtra != null) 'title_extra': titleExtra,
    'singer': singers,
    'album': {'name': albumName, 'mid': albumMid},
    'interval': interval,
    'file': {
      'media_mid': mediaMid,
      'size_128mp3': size128,
      'size_320mp3': size320,
      'size_flac': sizeFlac,
      'size_hires': sizeHires,
    },
  };
}

Map<String, dynamic> _body(List<Map<String, dynamic>> items, {int? total}) => {
  'code': 0,
  'req': {
    'code': 0,
    'data': {
      'body': {'item_song': items},
      'meta': {'estimate_sum': total ?? items.length},
    },
  },
};

void main() {
  // Deterministic RNG so tests don't flake on searchid variance.
  final rng = Random(0);

  test('parses a full row into tx meta', () async {
    final dio = fakeDio((_) => _body([_row()]));
    final result = await TxMusicSearch(dio, random: rng).search('test');
    expect(result.source, MusicSource.tx);
    expect(result.list, hasLength(1));
    final item = result.list.single;
    expect(item.id, 'tx_smid1');
    expect(item.name, '歌名');
    expect(item.singer, '周杰伦');
    expect(item.interval, const Duration(seconds: 224));

    final meta = item.meta as MusicInfoMetaTx;
    expect(meta.songId, 'smid1');
    expect(meta.strMediaMid, 'media1');
    expect(meta.innerSongId, 12345);
    expect(meta.albumMid, 'albMid');
    expect(meta.albumName, '专辑');
    expect(meta.qualities.map((q) => q.quality), [
      Quality.q128k,
      Quality.q320k,
      Quality.flac,
    ]);
    expect(meta.picUrl,
        'https://y.gtimg.cn/music/photo_new/T002R500x500M000albMid.jpg');
  });

  test('uses singer mid for cover when album mid is empty or "空"', () async {
    final dio = fakeDio(
      (_) => _body([_row(albumMid: '空')]),
    );
    final meta = (await TxMusicSearch(dio, random: rng).search('x'))
        .list
        .single
        .meta as MusicInfoMetaTx;
    expect(meta.picUrl,
        'https://y.gtimg.cn/music/photo_new/T001R500x500M000singer_mid.jpg');
  });

  test('appends title_extra to name when present', () async {
    final dio = fakeDio(
      (_) => _body([_row(titleExtra: ' (Live)')]),
    );
    final item =
        (await TxMusicSearch(dio, random: rng).search('x')).list.single;
    expect(item.name, '歌名 (Live)');
  });

  test('sends zzc sign as query parameter', () async {
    final adapter = FakeHttpAdapter((_) => _body([]));
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await TxMusicSearch(dio, random: rng).search('test');
    final sign = adapter.requests.single.uri.queryParameters['sign'];
    expect(sign, isA<String>());
    expect(sign!.startsWith('zzc'), isTrue);
  });

  test('body.code != 0 retries and throws', () async {
    final adapter = FakeHttpAdapter(
      (_) => {
        'code': 0,
        'req': {'code': 1000},
      },
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await expectLater(
      TxMusicSearch(dio, random: rng).search('x'),
      throwsA(isA<NetworkSearchException>()),
    );
    // _maxRetries = 6
    expect(adapter.requests, hasLength(6));
  });

  test('skips quality entries with size=0', () async {
    final dio = fakeDio(
      (_) => _body([_row(size128: 0, size320: 8000000, sizeFlac: 0)]),
    );
    final meta = (await TxMusicSearch(dio, random: rng).search('x'))
        .list
        .single
        .meta as MusicInfoMetaTx;
    expect(meta.qualities.map((q) => q.quality), [Quality.q320k]);
  });

  test('drops rows with no file.media_mid', () async {
    final dio = fakeDio(
      (_) => _body([
        {
          'mid': 'a',
          'id': 1,
          'name': 'x',
          'singer': [],
          'album': {'name': '', 'mid': ''},
          'interval': 100,
          'file': {
            // no media_mid
            'size_128mp3': 0,
            'size_320mp3': 0,
            'size_flac': 0,
            'size_hires': 0,
          },
        },
      ]),
    );
    final result = await TxMusicSearch(dio, random: rng).search('x');
    expect(result.list, isEmpty);
  });
}
