import 'package:dio/dio.dart';

import '../../api_source.dart';
import '../../types.dart';
import '../source.dart';

/// In-memory [Source] implementation. Used by the UI agent to build and test
/// every screen without depending on real network calls.
///
/// Keyword-based exception injection (docs/contract.md §8.3):
///   'empty'   -> empty search result
///   'fail'    -> NetworkSearchException
///   'slow'    -> 3-second delay before returning
///   'blocked' -> play URL provider throws BlockedUrlException
///   'quality' -> play URL provider throws UnsupportedQualityException
class FakeSource implements Source {
  @override
  final MusicSource id;

  const FakeSource(this.id);

  @override
  String get displayName => id.displayName;

  @override
  List<Quality> get supportedQualities =>
      const [Quality.q128k, Quality.q320k];

  @override
  Future<SearchResult> search(
    String keyword,
    {int page = 1, int limit = 30, CancelToken? cancel}
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));

    if (keyword.contains('fail')) {
      throw NetworkSearchException(id, 'fake network failure');
    }
    if (keyword.contains('slow')) {
      await Future<void>.delayed(const Duration(seconds: 3));
    }
    if (keyword.contains('empty')) {
      return SearchResult(
        source: id,
        list: const [],
        page: page,
        limit: limit,
        total: 0,
        allPage: 0,
      );
    }

    final list = List.generate(
      limit.clamp(1, 20),
      (i) => _fakeMusicInfo(keyword, i),
    );
    return SearchResult(
      source: id,
      list: list,
      page: page,
      limit: limit,
      total: list.length,
      allPage: 1,
    );
  }

  @override
  Future<List<String>> tipSearch(
    String keyword,
    {CancelToken? cancel}
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (keyword.trim().length < 2) return const [];
    return [
      '$keyword 热门歌曲',
      '$keyword 的歌',
      '$keyword 精选',
    ];
  }

  @override
  Future<LyricInfo> getLyric(
    MusicInfo info,
    {CancelToken? cancel}
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const LyricInfo(
      lyric:
          '[00:00.00]假歌词：${'这是一首假歌'}\n'
          '[00:05.00]第二行：写给开发阶段的自己\n'
          '[00:10.00]第三行：真源接好就能替换\n'
          '[00:15.00]第四行：晚安',
    );
  }

  @override
  Future<String?> getPicUrl(
    MusicInfo info,
    {CancelToken? cancel}
  ) async => info.meta.picUrl;

  MusicInfo _fakeMusicInfo(String keyword, int i) {
    final songId = 'fake${id.code}$i';
    return MusicInfo(
      id: MusicInfo.buildId(id, songId),
      name: '$keyword · ${id.displayName} 第${i + 1}首',
      singer: '假歌手${i % 3}',
      source: id,
      interval: Duration(minutes: 3, seconds: (i * 7) % 60),
      meta: MusicInfoMetaOnline(
        songId: songId,
        albumName: '假专辑',
        picUrl: null,
        qualities: const [
          MusicQuality(quality: Quality.q128k, formattedSize: '3.1M'),
          MusicQuality(quality: Quality.q320k, formattedSize: '7.8M'),
        ],
      ),
    );
  }
}

/// In-memory [MusicUrlProvider]. Returns a public test audio URL so the UI
/// agent can drive just_audio end-to-end without hitting the real proxy.
class FakeMusicUrlProvider implements MusicUrlProvider {
  const FakeMusicUrlProvider();

  @override
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality,
    {CancelToken? cancel}
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final keyword = info.name;
    if (keyword.contains('blocked')) {
      throw const BlockedUrlException('fake blocked');
    }
    if (keyword.contains('quality')) {
      throw UnsupportedQualityException(quality, 'fake unsupported');
    }
    return MusicUrlInfo(
      id: info.id,
      url: 'https://www.kozco.com/tech/LRMonoPhase4.mp3',
      quality: quality,
    );
  }
}
