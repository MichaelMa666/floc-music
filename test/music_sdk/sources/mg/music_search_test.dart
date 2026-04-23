import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/mg/crypto.dart';
import 'package:floc_music/music_sdk/sources/mg/music_search.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

Map<String, dynamic> _song({
  String songId = 'sid1',
  String copyrightId = 'cpr1',
  String name = '歌名',
  List<Map<String, dynamic>> singerList = const [
    {'name': '周杰伦'},
  ],
  String album = '专辑',
  String albumId = 'alb1',
  int duration = 224,
  String? img3 = '/img/cover.jpg',
  List<Map<String, dynamic>> audioFormats = const [
    {'formatType': 'PQ', 'asize': 3500000},
    {'formatType': 'HQ', 'asize': 8000000},
  ],
}) {
  return {
    'songId': songId,
    'copyrightId': copyrightId,
    'name': name,
    'singerList': singerList,
    'album': album,
    'albumId': albumId,
    'duration': duration,
    'img3': img3,
    'audioFormats': audioFormats,
    'lrcUrl': 'https://lrc.example/$copyrightId',
    'mrcurl': 'https://mrc.example/$copyrightId',
    'trcUrl': 'https://trc.example/$copyrightId',
  };
}

Map<String, dynamic> _body(List<List<Map<String, dynamic>>> buckets, {int? total}) => {
  'code': '000000',
  'songResultData': {
    'resultList': buckets,
    'totalCount': total ?? buckets.fold<int>(0, (sum, b) => sum + b.length),
  },
};

void main() {
  group('MgSignature', () {
    test('sign is a 32-char lowercase hex MD5', () {
      final sig = MgSignature.forSearch(
        '周杰伦',
        now: DateTime.fromMillisecondsSinceEpoch(1000000000000),
      );
      expect(sig.sign, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(sig.deviceId, '963B7AA0D21511ED807EE5846EC87D20');
      expect(sig.timestamp, '1000000000000');
    });

    test('same input → same sign (deterministic)', () {
      final a = MgSignature.forSearch('x', now: DateTime(2024));
      final b = MgSignature.forSearch('x', now: DateTime(2024));
      expect(a.sign, b.sign);
    });

    test('different query → different sign', () {
      final a = MgSignature.forSearch('a', now: DateTime(2024));
      final b = MgSignature.forSearch('b', now: DateTime(2024));
      expect(a.sign, isNot(b.sign));
    });

    test('different timestamp → different sign', () {
      final a = MgSignature.forSearch('x', now: DateTime(2024, 1, 1));
      final b = MgSignature.forSearch('x', now: DateTime(2024, 1, 2));
      expect(a.sign, isNot(b.sign));
    });
  });

  group('MgMusicSearch', () {
    test('flattens nested resultList buckets and dedupes by copyrightId', () async {
      final dio = fakeDio(
        (_) => _body([
          [_song(songId: 's1', copyrightId: 'c1')],
          [
            _song(songId: 's2', copyrightId: 'c2'),
            _song(songId: 's3', copyrightId: 'c1'), // duplicate copyright
          ],
        ]),
      );
      final result = await MgMusicSearch(dio).search('x');
      expect(result.list, hasLength(2));
      expect(result.list.map((m) => m.id), ['mg_s1', 'mg_s2']);
    });

    test('maps formatType PQ/HQ/SQ/ZQ24 to quality levels', () async {
      final dio = fakeDio(
        (_) => _body([
          [
            _song(
              audioFormats: const [
                {'formatType': 'PQ', 'asize': 3500000},
                {'formatType': 'HQ', 'asize': 8000000},
                {'formatType': 'SQ', 'asize': 28000000},
                {'formatType': 'ZQ24', 'asize': 80000000},
              ],
            ),
          ],
        ]),
      );
      final meta = (await MgMusicSearch(dio).search('x')).list.single.meta
          as MusicInfoMetaMg;
      expect(meta.qualities.map((q) => q.quality), [
        Quality.q128k,
        Quality.q320k,
        Quality.flac,
        Quality.flac24bit,
      ]);
    });

    test('prefixes relative img with musicapp host', () async {
      final dio = fakeDio(
        (_) => _body([
          [_song(img3: '/img/relative.jpg')],
        ]),
      );
      final meta = (await MgMusicSearch(dio).search('x')).list.single.meta
          as MusicInfoMetaMg;
      expect(meta.picUrl, 'http://d.musicapp.migu.cn/img/relative.jpg');
    });

    test('leaves absolute img URL untouched', () async {
      final dio = fakeDio(
        (_) => _body([
          [_song(img3: 'https://cdn.example/x.jpg')],
        ]),
      );
      final meta = (await MgMusicSearch(dio).search('x')).list.single.meta
          as MusicInfoMetaMg;
      expect(meta.picUrl, 'https://cdn.example/x.jpg');
    });

    test('populates copyrightId / lrcUrl / mrcUrl / trcUrl on meta', () async {
      final dio = fakeDio(
        (_) => _body([
          [_song(copyrightId: 'cpX')],
        ]),
      );
      final meta = (await MgMusicSearch(dio).search('x')).list.single.meta
          as MusicInfoMetaMg;
      expect(meta.copyrightId, 'cpX');
      expect(meta.lrcUrl, 'https://lrc.example/cpX');
      expect(meta.mrcUrl, 'https://mrc.example/cpX');
      expect(meta.trcUrl, 'https://trc.example/cpX');
    });

    test('code != 000000 retries and throws NetworkSearchException', () async {
      final adapter = FakeHttpAdapter(
        (_) => {'code': '400001', 'info': 'bad sign'},
      );
      final dio = fakeDio((_) => null);
      dio.httpClientAdapter = adapter;

      await expectLater(
        MgMusicSearch(dio).search('x'),
        throwsA(isA<NetworkSearchException>()),
      );
      expect(adapter.requests, hasLength(3));
    });

    test('sends sign / deviceId / timestamp headers', () async {
      final adapter = FakeHttpAdapter((_) => _body([[]]));
      final dio = fakeDio((_) => null);
      dio.httpClientAdapter = adapter;
      await MgMusicSearch(dio).search('周杰伦');
      final headers = adapter.requests.single.headers;
      expect(headers['sign'], isA<String>());
      expect(headers['deviceId'], '963B7AA0D21511ED807EE5846EC87D20');
      expect(headers['timestamp'], isA<String>());
    });
  });
}
