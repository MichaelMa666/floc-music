import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/wy/music_search.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

Map<String, dynamic> _row({
  int id = 12345,
  String name = '歌名',
  List<Map<String, dynamic>> ar = const [
    {'name': '周杰伦'},
  ],
  String albumName = '专辑',
  int albumId = 1001,
  String? picUrl = 'https://p1.music.126.net/cover.jpg',
  int dtMs = 224000,
  int maxbr = 999000,
  String maxBrLevel = 'hires',
  int? sizeL = 3_500_000,
  int? sizeH = 8_000_000,
  int? sizeSq = 28_000_000,
  int? sizeHr = 80_000_000,
}) {
  return {
    'baseInfo': {
      'simpleSongData': {
        'id': id,
        'name': name,
        'ar': ar,
        'al': {
          'name': albumName,
          'id': albumId,
          'picUrl': picUrl,
        },
        'dt': dtMs,
        'privilege': {'maxbr': maxbr, 'maxBrLevel': maxBrLevel},
        if (sizeL != null) 'l': {'size': sizeL},
        if (sizeH != null) 'h': {'size': sizeH},
        if (sizeSq != null) 'sq': {'size': sizeSq},
        if (sizeHr != null) 'hr': {'size': sizeHr},
      },
    },
  };
}

Map<String, dynamic> _body(List<Map<String, dynamic>> resources, {int? total}) => {
  'code': 200,
  'data': {'resources': resources, 'totalCount': total ?? resources.length},
};

void main() {
  test('parses a full row with all 4 qualities (maxbr=999000, hires)', () async {
    final dio = fakeDio((_) => _body([_row()]));
    final result = await WyMusicSearch(dio).search('test');
    expect(result.source, MusicSource.wy);
    expect(result.list, hasLength(1));
    final item = result.list.single;
    expect(item.id, 'wy_12345');
    expect(item.name, '歌名');
    expect(item.singer, '周杰伦');
    expect(item.interval, const Duration(milliseconds: 224000));

    final meta = item.meta as MusicInfoMetaOnline;
    expect(meta.songId, '12345');
    expect(meta.albumId, '1001');
    expect(meta.picUrl, 'https://p1.music.126.net/cover.jpg');
    // reversed → highest first
    expect(meta.qualities.map((q) => q.quality), [
      Quality.q128k,
      Quality.q320k,
      Quality.flac,
      Quality.flac24bit,
    ]);
  });

  test('maxbr=320000 yields 128k + 320k only (no flac)', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(maxbr: 320000, maxBrLevel: 'exhigh', sizeHr: null, sizeSq: null),
      ]),
    );
    final meta = (await WyMusicSearch(dio).search('x')).list.single.meta
        as MusicInfoMetaOnline;
    expect(meta.qualities.map((q) => q.quality), [
      Quality.q128k,
      Quality.q320k,
    ]);
  });

  test('maxbr=128000 yields only 128k', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(
          maxbr: 128000,
          maxBrLevel: 'standard',
          sizeHr: null,
          sizeSq: null,
          sizeH: null,
        ),
      ]),
    );
    final meta = (await WyMusicSearch(dio).search('x')).list.single.meta
        as MusicInfoMetaOnline;
    expect(meta.qualities.map((q) => q.quality), [Quality.q128k]);
  });

  test('joins multiple ar entries with 、', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(ar: const [
          {'name': '周杰伦'},
          {'name': '陶喆'},
        ]),
      ]),
    );
    final item = (await WyMusicSearch(dio).search('x')).list.single;
    expect(item.singer, '周杰伦、陶喆');
  });

  test('code != 200 retries and throws NetworkSearchException', () async {
    final adapter = FakeHttpAdapter(
      (_) => {'code': 500, 'message': 'server fail'},
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await expectLater(
      WyMusicSearch(dio).search('x'),
      throwsA(isA<NetworkSearchException>()),
    );
    expect(adapter.requests, hasLength(3));
  });

  test('POSTs form-urlencoded body with a `params` field', () async {
    final adapter = FakeHttpAdapter((_) => _body([]));
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await WyMusicSearch(dio).search('hi');
    final req = adapter.requests.single;
    expect(req.method, 'POST');
    expect(req.contentType, contains('application/x-www-form-urlencoded'));
    expect(req.data, isA<Map>());
    expect((req.data as Map)['params'], isA<String>());
  });

  test('dt=0 → null interval', () async {
    final dio = fakeDio((_) => _body([_row(dtMs: 0)]));
    final item = (await WyMusicSearch(dio).search('x')).list.single;
    expect(item.interval, isNull);
  });

  test('empty resources → empty SearchResult', () async {
    final dio = fakeDio((_) => _body([], total: 0));
    final result = await WyMusicSearch(dio).search('nothing');
    expect(result.list, isEmpty);
    expect(result.total, 0);
  });
}
