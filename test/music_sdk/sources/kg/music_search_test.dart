import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kg/music_search.dart';
import 'package:floc_music/music_sdk/types.dart';

import '../../_fake_dio.dart';

Map<String, dynamic> _row({
  String audioId = 'aid1',
  String fileHash = 'fh1',
  int fileSize = 3_500_000,
  String? hqHash,
  int? hqSize,
  String? sqHash,
  int? sqSize,
  String? resHash,
  int? resSize,
  String songName = '歌名',
  List<Map<String, dynamic>> singers = const [
    {'name': '周杰伦'},
  ],
  String albumName = '专辑',
  String albumId = 'alb1',
  int duration = 224,
  List<dynamic> grp = const [],
}) {
  return {
    'Audioid': audioId,
    'FileHash': fileHash,
    'FileSize': fileSize,
    'HQFileHash': hqHash ?? '',
    'HQFileSize': hqSize ?? 0,
    'SQFileHash': sqHash ?? '',
    'SQFileSize': sqSize ?? 0,
    'ResFileHash': resHash ?? '',
    'ResFileSize': resSize ?? 0,
    'SongName': songName,
    'Singers': singers,
    'AlbumName': albumName,
    'AlbumID': albumId,
    'Duration': duration,
    'Grp': grp,
  };
}

Map<String, dynamic> _body(List<Map<String, dynamic>> list, {int? total}) => {
  'error_code': 0,
  'data': {'total': total ?? list.length, 'lists': list},
};

void main() {
  test('parses a full row into a MusicInfo with kg meta', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(
          hqHash: 'hq1',
          hqSize: 8_000_000,
          sqHash: 'sq1',
          sqSize: 28_000_000,
        ),
      ]),
    );

    final result = await KgMusicSearch(dio).search('test');

    expect(result.source, MusicSource.kg);
    expect(result.page, 1);
    expect(result.total, 1);
    expect(result.list, hasLength(1));

    final item = result.list.single;
    expect(item.id, 'kg_aid1');
    expect(item.name, '歌名');
    expect(item.singer, '周杰伦');
    expect(item.interval, const Duration(seconds: 224));

    final meta = item.meta as MusicInfoMetaKg;
    expect(meta.songId, 'aid1');
    expect(meta.hash, 'fh1');
    expect(meta.albumName, '专辑');
    expect(meta.albumId, 'alb1');
    expect(meta.qualities.map((q) => q.quality), [
      Quality.q128k,
      Quality.q320k,
      Quality.flac,
    ]);
    expect(meta.qualities[0].hash, 'fh1');
    expect(meta.qualities[1].hash, 'hq1');
    expect(meta.qualities[2].hash, 'sq1');
  });

  test('decodes HTML entities in song/singer/album', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(
          songName: 'A &amp; B',
          singers: const [
            {'name': 'X &amp; Y'},
          ],
          albumName: '&lt;专辑&gt;',
        ),
      ]),
    );
    final item = (await KgMusicSearch(dio).search('x')).list.single;
    expect(item.name, 'A & B');
    expect(item.singer, 'X & Y');
    expect((item.meta as MusicInfoMetaKg).albumName, '<专辑>');
  });

  test('joins multiple singers with 、', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(
          singers: const [
            {'name': '周杰伦'},
            {'name': '陶喆'},
          ],
        ),
      ]),
    );
    final item = (await KgMusicSearch(dio).search('x')).list.single;
    expect(item.singer, '周杰伦、陶喆');
  });

  test('Duration=0 results in null interval', () async {
    final dio = fakeDio((_) => _body([_row(duration: 0)]));
    final item = (await KgMusicSearch(dio).search('x')).list.single;
    expect(item.interval, isNull);
  });

  test('dedupes rows with identical Audioid+FileHash', () async {
    final dio = fakeDio(
      (_) => _body([
        _row(audioId: 'x', fileHash: 'h'),
        _row(audioId: 'x', fileHash: 'h'),
      ]),
    );
    final result = await KgMusicSearch(dio).search('x');
    expect(result.list, hasLength(1));
  });

  test('empty list yields empty SearchResult (not exception)', () async {
    final dio = fakeDio((_) => _body(const [], total: 0));
    final result = await KgMusicSearch(dio).search('nothing');
    expect(result.list, isEmpty);
    expect(result.total, 0);
    expect(result.hasMore, isFalse);
  });

  test('error_code != 0 retries 3 times then throws', () async {
    final adapter = FakeHttpAdapter(
      (_) => {'error_code': 1, 'data': null},
    );
    final dio = fakeDio((_) => {'error_code': 1, 'data': null});
    // Swap in the counting adapter so we can see retry count.
    dio.httpClientAdapter = adapter;

    await expectLater(
      KgMusicSearch(dio).search('x'),
      throwsA(isA<NetworkSearchException>()),
    );
    expect(adapter.requests, hasLength(3));
  });

  test('computes allPage from total/limit', () async {
    final dio = fakeDio((_) => _body([_row()], total: 61));
    final result = await KgMusicSearch(dio).search('x', limit: 30);
    expect(result.total, 61);
    expect(result.allPage, 3);
    expect(result.hasMore, isTrue);
  });

  test('skips qualities whose hash is missing even when size > 0', () async {
    // Mirrors defensive-over-lx behavior: if HQFileSize > 0 but HQFileHash is
    // empty, we drop the quality rather than push a useless entry. Worth
    // pinning so a future "match lx exactly" refactor sees the decision.
    final dio = fakeDio(
      (_) => _body([
        _row(hqHash: '', hqSize: 8_000_000),
      ]),
    );
    final item = (await KgMusicSearch(dio).search('x')).list.single;
    final meta = item.meta as MusicInfoMetaKg;
    expect(meta.qualities.map((q) => q.quality), [Quality.q128k]);
  });
}
