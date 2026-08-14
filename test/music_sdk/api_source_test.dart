import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/api_source.dart';
import 'package:floc_music/music_sdk/types.dart';

import '_fake_dio.dart';

MusicInfo _kg({String songId = 'aid', String hash = 'HASH1'}) => MusicInfo(
  id: MusicInfo.buildId(MusicSource.kg, songId),
  name: 'song',
  singer: 'x',
  source: MusicSource.kg,
  interval: const Duration(seconds: 200),
  meta: MusicInfoMetaKg(songId: songId, albumName: '', hash: hash),
);

MusicInfo _wy({String songId = 'wid'}) => MusicInfo(
  id: MusicInfo.buildId(MusicSource.wy, songId),
  name: 'song',
  singer: 'x',
  source: MusicSource.wy,
  interval: const Duration(seconds: 200),
  meta: MusicInfoMetaOnline(songId: songId, albumName: ''),
);

void main() {
  group('KuwoSearchUrlProvider', () {
    test('resolves by title + singer and maps 320k to br=5', () async {
      final adapter = FakeHttpAdapter(
        (_) => {
          'code': 1,
          'data': {'song': 'song', 'singer': 'x', 'url': 'http://cdn/song.mp3'},
        },
      );
      final dio = fakeDio((_) => null)..httpClientAdapter = adapter;

      final result = await KuwoSearchUrlProvider(
        dio: dio,
      ).getUrl(_wy(), Quality.q320k);

      expect(result.url, 'http://cdn/song.mp3');
      expect(adapter.requests.single.queryParameters['msg'], 'songx');
      expect(adapter.requests.single.queryParameters['br'], 5);
    });

    test('rejects a mismatched search result', () async {
      final dio = fakeDio(
        (_) => {
          'data': {
            'song': 'different',
            'singer': 'someone',
            'url': 'http://cdn/wrong.mp3',
          },
        },
      );
      await expectLater(
        KuwoSearchUrlProvider(dio: dio).getUrl(_wy(), Quality.q128k),
        throwsA(isA<UrlNotFoundException>()),
      );
    });
  });

  test('success: returns MusicUrlInfo with returned url', () async {
    final dio = fakeDio((_) => {'code': 0, 'url': 'https://cdn/x.mp3'});
    final provider = LxmusicApiProvider(dio: dio);
    final info = await provider.getUrl(_wy(), Quality.q320k);
    expect(info.id, 'wy_wid');
    expect(info.url, 'https://cdn/x.mp3');
    expect(info.quality, Quality.q320k);
  });

  test('kg uses meta.hash for the songId path segment', () async {
    final adapter = FakeHttpAdapter(
      (_) => {'code': 0, 'url': 'https://cdn/x.mp3'},
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await LxmusicApiProvider(
      dio: dio,
    ).getUrl(_kg(hash: 'HASHXYZ'), Quality.q128k);
    expect(adapter.requests.single.path, contains('/url/kg/HASHXYZ/128k'));
  });

  test('non-kg sources use meta.songId', () async {
    final adapter = FakeHttpAdapter((_) => {'code': 0, 'url': 'u'});
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await LxmusicApiProvider(
      dio: dio,
    ).getUrl(_wy(songId: 'mid123'), Quality.q128k);
    expect(adapter.requests.single.path, contains('/url/wy/mid123/128k'));
  });

  test('sends X-Request-Key header from constructor', () async {
    final adapter = FakeHttpAdapter((_) => {'code': 0, 'url': 'u'});
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await LxmusicApiProvider(
      dio: dio,
      requestKey: 'my-key',
    ).getUrl(_wy(), Quality.q128k);
    expect(adapter.requests.single.headers['X-Request-Key'], 'my-key');
  });

  test(
    'body.code mapping: 1=Blocked, 2=NotFound, 5=RateLimited, other=Network',
    () async {
      Future<void> check(int code, Matcher exception) async {
        final dio = fakeDio((_) => {'code': code, 'url': null, 'msg': 'x'});
        await expectLater(
          LxmusicApiProvider(dio: dio).getUrl(_wy(), Quality.q128k),
          throwsA(exception),
        );
      }

      await check(1, isA<BlockedUrlException>());
      await check(2, isA<UrlNotFoundException>());
      await check(5, isA<RateLimitedUrlException>());
      await check(99, isA<NetworkUrlException>());
    },
  );

  test('code=0 but url missing → UrlNotFoundException', () async {
    final dio = fakeDio((_) => {'code': 0, 'url': ''});
    await expectLater(
      LxmusicApiProvider(dio: dio).getUrl(_wy(), Quality.q128k),
      throwsA(isA<UrlNotFoundException>()),
    );
  });

  test(
    'unsupported quality short-circuits to UnsupportedQualityException',
    () async {
      var hit = 0;
      final adapter = FakeHttpAdapter((_) {
        hit++;
        return {'code': 0, 'url': 'u'};
      });
      final dio = fakeDio((_) => null);
      dio.httpClientAdapter = adapter;
      await expectLater(
        LxmusicApiProvider(dio: dio).getUrl(_wy(), Quality.flac),
        throwsA(isA<UnsupportedQualityException>()),
      );
      expect(hit, 0);
    },
  );

  test('custom supportedQualities overrides defaults', () async {
    final dio = fakeDio((_) => {'code': 0, 'url': 'u'});
    final provider = LxmusicApiProvider(
      dio: dio,
      supportedQualities: const {Quality.flac},
    );
    final info = await provider.getUrl(_wy(), Quality.flac);
    expect(info.quality, Quality.flac);
  });

  test('trailing slash in baseUrl is stripped before path join', () async {
    final adapter = FakeHttpAdapter((_) => {'code': 0, 'url': 'u'});
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await LxmusicApiProvider(
      dio: dio,
      baseUrl: 'https://proxy.example/',
    ).getUrl(_wy(songId: 'abc'), Quality.q128k);
    // No doubled slash, correct path.
    final req = adapter.requests.single;
    expect(req.uri.toString(), 'https://proxy.example/url/wy/abc/128k');
  });

  test('transport error wraps in NetworkUrlException', () async {
    final dio = fakeDio((_) => Exception('boom'));
    await expectLater(
      LxmusicApiProvider(dio: dio).getUrl(_wy(), Quality.q128k),
      throwsA(isA<NetworkUrlException>()),
    );
  });
}
