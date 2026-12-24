import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:floc_music/features/audio/audiobook_models.dart';
import 'package:floc_music/features/audio/bili/bili_client.dart';
import 'package:floc_music/features/audio/bili/bili_source.dart';
import 'package:floc_music/features/audio/bili/bili_stream_server.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../music_sdk/_fake_dio.dart';

const _spi = {
  'code': 0,
  'data': {'b_3': 'v3', 'b_4': 'v4=='},
};

BiliSource _source(
  Object? Function(RequestOptions) api, [
  List<RequestOptions>? log,
]) => BiliSource(
  BiliClient(
    dio: fakeDio((o) {
      log?.add(o);
      return o.path.endsWith('/finger/spi') ? _spi : api(o);
    }),
  ),
  BiliStreamServer(dio: Dio()),
);

void main() {
  test('search sends the visitor cookie and lists full books first', () async {
    final log = <RequestOptions>[];
    final source = _source(
      (_) => {
        'code': 0,
        'data': {
          'result': [
            {'bvid': 'BVclip', 'title': '预告', 'duration': '3:20'},
            {'bvid': 'BVshort', 'title': '片段', 'duration': '30:00'},
            {
              'bvid': 'BVfull',
              'title': '《<em class="keyword">鬼吹灯</em>》全集 &amp; 番外',
              'author': 'UP',
              'pic': '//i0.hdslb.com/a.jpg',
              'duration': '9556:0',
            },
          ],
        },
      },
      log,
    );
    final books = await source.search(' 鬼吹灯 周建龙 ');
    expect(books.map((b) => b.id), ['BVfull', 'BVshort']);
    expect(books.first.name, '《鬼吹灯》全集 & 番外');
    expect(books.first.cover, 'https://i0.hdslb.com/a.jpg');
    expect(books.first.sourceLabel, 'B站');
    expect(log.last.queryParameters['keyword'], '鬼吹灯 周建龙 有声书');
    expect(log.last.headers['Cookie'], 'buvid3=v3; buvid4=v4%3D%3D');

    await source.search('三体');
    expect(log.where((o) => o.path.endsWith('/finger/spi')), hasLength(1));
  });

  test('keyword and duration helpers', () {
    expect(BiliSource.audiobookKeyword('三体 广播剧'), '三体 广播剧');
    expect(
      BiliSource.parseDuration('1:02:03'),
      const Duration(hours: 1, minutes: 2, seconds: 3),
    );
    expect(BiliSource.parseDuration('x'), Duration.zero);
  });

  test('分P become episodes, fetched once per open', () async {
    final log = <RequestOptions>[];
    final source = _source(
      (_) => {
        'code': 0,
        'data': {
          'title': '鬼吹灯',
          'owner': {'name': 'UP'},
          'pages': [
            {'cid': 11, 'part': '精绝古城01'},
            {'cid': 12, 'part': ''},
          ],
        },
      },
      log,
    );
    final book = await source.bookDetail('BV1');
    final eps = await source.episodePage(book, source.pageForIndex(1));
    expect(book.totalEpisodes, 2);
    expect(eps.map((e) => (e.cid, e.title, e.index)), [
      ('11', '精绝古城01', 0),
      ('12', '第2集', 1),
    ]);
    expect(log.where((o) => o.path.endsWith('/view')), hasLength(1));
  });

  test('a resumed book loads its episodes without a detail call', () async {
    final source = _source(
      (_) => {
        'code': 0,
        'data': {
          'title': 'x',
          'pages': [
            {'cid': 1, 'part': 'a'},
          ],
        },
      },
    );
    const saved = AudioBook(id: 'BV1', name: 'x', source: 'bili');
    expect(await source.episodePage(saved, 1), hasLength(1));
  });

  test('picks the best bitrate and avoids P2P mirrors', () {
    expect(
      BiliSource.pickAudioUrl([
        {'bandwidth': 60000, 'baseUrl': 'https://upos.bilivideo.com/low.m4s'},
        {
          'bandwidth': 120000,
          'baseUrl': 'https://x.mcdn.bilivideo.cn:8082/hi.m4s',
          'backupUrl': ['https://upos.bilivideo.com/hi.m4s'],
        },
      ]),
      'https://upos.bilivideo.com/hi.m4s',
    );
    expect(BiliSource.pickAudioUrl(null), isNull);
  });

  test('risk control and dead videos are not retried', () async {
    for (final reply in [
      const FakeHttpResponse(statusCode: 412, body: ''),
      {'code': -412, 'message': 'request was banned'},
      {'code': 62002, 'message': '稿件不可见'},
    ]) {
      final log = <RequestOptions>[];
      await expectLater(
        _source((_) => reply, log).resolveAudioUrl('BV1', '1'),
        throwsA(
          isA<BiliException>().having((e) => e.retryable, 'retryable', false),
        ),
      );
      expect(log.where((o) => o.path.endsWith('/playurl')), hasLength(1));
    }
  });

  group('BiliStreamServer', () {
    // ftyp(16) + sidx(56: v0, timescale 1000, two fragments) + media.
    Uint8List file() {
      final b = ByteData(16 + 56 + 30);
      void tag(int at, String s) {
        for (var i = 0; i < 4; i++) {
          b.setUint8(at + i, s.codeUnitAt(i));
        }
      }

      b.setUint32(0, 16);
      tag(4, 'ftyp');
      b.setUint32(16, 56);
      tag(20, 'sidx');
      b.setUint32(32, 1000);
      b.setUint16(46, 2);
      b
        ..setUint32(48, 10)
        ..setUint32(52, 5000)
        ..setUint32(60, 20)
        ..setUint32(64, 2500);
      for (var i = 72; i < b.lengthInBytes; i++) {
        b.setUint8(i, i);
      }
      return b.buffer.asUint8List();
    }

    test('turns the sidx index into a byte-range playlist', () {
      final playlist = BiliStreamServer.buildPlaylist(file())!;
      expect(playlist, contains('#EXT-X-TARGETDURATION:5\n'));
      expect(playlist, contains('BYTERANGE="16@0"'));
      expect(playlist, contains('#EXTINF:5.00000,\n#EXT-X-BYTERANGE:10@72\n'));
      expect(playlist, contains('#EXTINF:2.50000,\n#EXT-X-BYTERANGE:20@82\n'));

      int? needed;
      final cut = Uint8List.sublistView(file(), 0, 40);
      BiliStreamServer.buildPlaylist(cut, needed: (n) => needed = n);
      expect(needed, 72);
      expect(BiliStreamServer.buildPlaylist(Uint8List(32)), isNull);
    });

    test('serves ranges with the Referer and renews an expired URL', () async {
      final content = file();
      final seen = <RequestOptions>[];
      var expired = false;
      final dio = Dio()
        ..httpClientAdapter = _Ranges((o) {
          seen.add(o);
          return expired && o.uri.path == '/1' ? null : content;
        });
      var resolves = 0;
      final url = await BiliStreamServer(
        dio: dio,
      ).serve(() async => 'https://cdn/${++resolves}');
      expect(url, endsWith('/index.m3u8'));

      expired = true;
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(url).resolve('audio.m4a'));
      req.headers.set('Range', 'bytes=72-81');
      final resp = await req.close();
      final body = await resp.expand((b) => b).toList();
      client.close();
      expect(resp.statusCode, 206);
      expect(body, content.sublist(72, 82));
      expect(resolves, 2);
      expect(seen.last.headers['Referer'], 'https://www.bilibili.com/');
    });
  });
}

/// Answers Range requests from the returned bytes, or 403 for null.
class _Ranges implements HttpClientAdapter {
  _Ranges(this.content);
  final Uint8List? Function(RequestOptions) content;

  @override
  Future<ResponseBody> fetch(RequestOptions o, _, _) async {
    final data = content(o);
    if (data == null) return ResponseBody.fromString('', 403);
    final m = RegExp(r'bytes=(\d+)-(\d+)').firstMatch('${o.headers['Range']}')!;
    final start = int.parse(m[1]!);
    final end = int.parse(m[2]!).clamp(0, data.length - 1);
    return ResponseBody.fromBytes(
      data.sublist(start, end + 1),
      206,
      headers: {
        'content-range': ['bytes $start-$end/${data.length}'],
        'content-length': ['${end + 1 - start}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
