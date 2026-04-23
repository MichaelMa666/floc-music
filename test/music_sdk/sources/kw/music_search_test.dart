import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kw/music_search.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

Map<String, dynamic> _row({
  String musicRid = 'MUSIC_12345',
  String name = '歌名',
  String artist = '周杰伦',
  String album = '专辑',
  String albumId = 'alb1',
  int duration = 224,
  String nMinfo =
      'level:B,bitrate:128,format:mp3,size:3.22M;level:A,bitrate:320,format:mp3,size:8.04M',
}) {
  return {
    'MUSICRID': musicRid,
    'SONGNAME': name,
    'ARTIST': artist,
    'ALBUM': album,
    'ALBUMID': albumId,
    'DURATION': duration,
    'N_MINFO': nMinfo,
  };
}

Map<String, dynamic> _body(List<Map<String, dynamic>> list, {int? total}) => {
  'TOTAL': (total ?? list.length).toString(),
  'SHOW': list.length.toString(),
  'abslist': list,
};

void main() {
  test('parses a row with 128k + 320k into an online-meta MusicInfo', () async {
    final dio = fakeDio((_) => _body([_row()]));
    final result = await KwMusicSearch(dio).search('test');
    expect(result.source, MusicSource.kw);
    expect(result.list, hasLength(1));
    final item = result.list.single;
    expect(item.id, 'kw_12345');
    expect(item.name, '歌名');
    expect(item.singer, '周杰伦');
    expect(item.interval, const Duration(seconds: 224));
    final meta = item.meta as MusicInfoMetaOnline;
    expect(meta.songId, '12345');
    expect(meta.albumName, '专辑');
    expect(meta.albumId, 'alb1');
    expect(
      meta.qualities.map((q) => q.quality),
      [Quality.q320k, Quality.q128k], // reversed to high-first
    );
    expect(meta.qualities[0].formattedSize, '8.04M');
    expect(meta.qualities[1].formattedSize, '3.22M');
  });

  test("replaces '&' with '、' in singer (lx's formatSinger)", () async {
    final dio = fakeDio(
      (_) => _body([_row(artist: '周杰伦&陶喆&蔡依林')]),
    );
    final item = (await KwMusicSearch(dio).search('x')).list.single;
    expect(item.singer, '周杰伦、陶喆、蔡依林');
  });

  test('skips N_MINFO segments with unknown bitrates', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(
          nMinfo:
              'level:X,bitrate:777,format:mp3,size:1.00M;level:B,bitrate:128,format:mp3,size:3.22M',
        ),
      ]),
    );
    final meta = (await KwMusicSearch(dio).search('x')).list.single.meta
        as MusicInfoMetaOnline;
    expect(meta.qualities.map((q) => q.quality), [Quality.q128k]);
  });

  test('Duration=0 → null interval', () async {
    final dio = fakeDio((_) => _body([_row(duration: 0)]));
    final item = (await KwMusicSearch(dio).search('x')).list.single;
    expect(item.interval, isNull);
  });

  test('SHOW=0 with TOTAL>0 triggers retry then throws', () async {
    final adapter = FakeHttpAdapter(
      (_) => {'TOTAL': '42', 'SHOW': '0', 'abslist': []},
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;

    await expectLater(
      KwMusicSearch(dio).search('x'),
      throwsA(isA<NetworkSearchException>()),
    );
    expect(adapter.requests, hasLength(3));
  });

  test('empty abslist yields empty SearchResult (no exception)', () async {
    final dio = fakeDio((_) => _body([], total: 0));
    final result = await KwMusicSearch(dio).search('nothing');
    expect(result.list, isEmpty);
    expect(result.total, 0);
  });

  test('computes allPage from TOTAL / limit', () async {
    final dio = fakeDio((_) => _body([_row()], total: 75));
    final result = await KwMusicSearch(dio).search('x', limit: 30);
    expect(result.total, 75);
    expect(result.allPage, 3);
    expect(result.hasMore, isTrue);
  });

  test('strips MUSIC_ prefix from songId', () async {
    final dio = fakeDio((_) => _body([_row(musicRid: 'MUSIC_98765')]));
    final meta = (await KwMusicSearch(dio).search('x')).list.single.meta
        as MusicInfoMetaOnline;
    expect(meta.songId, '98765');
  });
}
