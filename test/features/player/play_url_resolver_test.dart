import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/features/player/play_url_resolver.dart';
import 'package:floc_music/music_sdk/api_source.dart';
import 'package:floc_music/music_sdk/music_sdk.dart';
import 'package:floc_music/music_sdk/types.dart';

class _FakeUrlProvider implements MusicUrlProvider {
  final Map<String, MusicUrlInfo> urls;
  final Map<String, MusicUrlException> errors;
  final List<String> calls = [];

  _FakeUrlProvider({this.urls = const {}, this.errors = const {}});

  @override
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    calls.add(info.id);
    final err = errors[info.id];
    if (err != null) throw err;
    final url = urls[info.id];
    if (url != null) return url;
    throw const UrlNotFoundException('fake: no url for id');
  }
}

class _FakeSdk extends MusicSdk {
  _FakeSdk(this._others)
      : super(sources: const {}, urlProvider: _FakeUrlProvider());

  final List<MusicInfo> _others;

  @override
  Future<List<MusicInfo>> findMusic(MusicInfo target, {CancelToken? cancel}) async {
    return _others;
  }
}

// A concrete SDK that knows no sources — findMusic would normally throw.
class _ThrowingSdk extends MusicSdk {
  _ThrowingSdk() : super(sources: const {}, urlProvider: _FakeUrlProvider());

  @override
  Future<List<MusicInfo>> findMusic(MusicInfo target, {CancelToken? cancel}) {
    throw StateError('boom');
  }
}

MusicInfo _info(MusicSource source, String id) => MusicInfo(
  id: MusicInfo.buildId(source, id),
  name: 'n',
  singer: 's',
  source: source,
  interval: const Duration(seconds: 200),
  meta: MusicInfoMetaOnline(songId: id, albumName: ''),
);

MusicUrlInfo _urlFor(MusicInfo info) =>
    MusicUrlInfo(id: info.id, url: 'https://cdn/${info.id}.mp3', quality: Quality.q320k);

void main() {
  test('happy path: primary song resolves directly', () async {
    final song = _info(MusicSource.wy, 'a');
    final provider = _FakeUrlProvider(urls: {song.id: _urlFor(song)});
    final resolver = ProxyPlayUrlResolver(sdk: _FakeSdk(const []), urlProvider: provider);

    final r = await resolver.resolve(song, Quality.q320k);
    expect(r.info.id, song.id);
    expect(r.url.url, 'https://cdn/wy_a.mp3');
    expect(provider.calls, [song.id]);
  });

  test('primary fails → walks findMusic candidates until one works', () async {
    final song = _info(MusicSource.wy, 'a');
    final alt1 = _info(MusicSource.kg, 'b');
    final alt2 = _info(MusicSource.tx, 'c');

    final provider = _FakeUrlProvider(
      urls: {alt2.id: _urlFor(alt2)},
      errors: {
        song.id: const BlockedUrlException(),
        alt1.id: const UrlNotFoundException(),
      },
    );

    final resolver = ProxyPlayUrlResolver(
      sdk: _FakeSdk([alt1, alt2]),
      urlProvider: provider,
    );

    final r = await resolver.resolve(song, Quality.q320k);
    expect(r.info.id, alt2.id, reason: 'should switch to the alt that worked');
    expect(r.url.url, 'https://cdn/tx_c.mp3');
    expect(provider.calls, [song.id, alt1.id, alt2.id]);
  });

  test('primary fails + no alternatives → UrlNotFoundException', () async {
    final song = _info(MusicSource.wy, 'a');
    final provider = _FakeUrlProvider(
      errors: {song.id: const BlockedUrlException()},
    );
    final resolver = ProxyPlayUrlResolver(
      sdk: _FakeSdk(const []),
      urlProvider: provider,
    );

    await expectLater(
      resolver.resolve(song, Quality.q320k),
      throwsA(isA<UrlNotFoundException>()),
    );
  });

  test('primary fails + all alternatives fail → UrlNotFoundException', () async {
    final song = _info(MusicSource.wy, 'a');
    final alt1 = _info(MusicSource.kg, 'b');
    final alt2 = _info(MusicSource.tx, 'c');
    final provider = _FakeUrlProvider(
      errors: {
        song.id: const BlockedUrlException(),
        alt1.id: const UrlNotFoundException(),
        alt2.id: const RateLimitedUrlException(),
      },
    );
    final resolver = ProxyPlayUrlResolver(
      sdk: _FakeSdk([alt1, alt2]),
      urlProvider: provider,
    );

    await expectLater(
      resolver.resolve(song, Quality.q320k),
      throwsA(isA<UrlNotFoundException>()),
    );
  });

  test('findMusic throwing does not escape resolve', () async {
    final song = _info(MusicSource.wy, 'a');
    final provider = _FakeUrlProvider(
      errors: {song.id: const BlockedUrlException()},
    );
    final resolver = ProxyPlayUrlResolver(
      sdk: _ThrowingSdk(),
      urlProvider: provider,
    );

    await expectLater(
      resolver.resolve(song, Quality.q320k),
      throwsA(isA<UrlNotFoundException>()),
    );
  });
}
