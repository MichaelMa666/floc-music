import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/features/share/share_codec.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _song(MusicInfoMeta meta, MusicSource source) => MusicInfo(
  id: MusicInfo.buildId(source, meta.songId),
  name: '夜曲',
  singer: '周杰伦',
  source: source,
  interval: const Duration(minutes: 3, seconds: 44),
  meta: meta,
);

void main() {
  group('encodeSongLink / decodeSongLink round-trip', () {
    test('online meta (wy) survives the link', () {
      final info = _song(
        const MusicInfoMetaOnline(
          songId: 'songid',
          albumName: '十一月的萧邦',
          picUrl: 'https://pic.example/x.jpg',
          albumId: 'aid',
          qualities: [
            MusicQuality(quality: Quality.q128k, formattedSize: '3.1 MB'),
          ],
        ),
        MusicSource.wy,
      );
      final rt = decodeSongLink(encodeSongLink(info))!;
      expect(rt.id, info.id);
      expect(rt.name, info.name);
      expect(rt.singer, info.singer);
      expect(rt.source, info.source);
      expect(rt.interval, info.interval);
      expect((rt.meta as MusicInfoMetaOnline).picUrl, info.meta.picUrl);
    });

    test('kg hash-based meta survives the link', () {
      final info = _song(
        const MusicInfoMetaKg(
          songId: 'audioid',
          albumName: 'alb',
          hash: 'FH',
          albumId: 'aid',
          qualities: [MusicQuality(quality: Quality.q320k, hash: 'HQ')],
        ),
        MusicSource.kg,
      );
      final rt = decodeSongLink(encodeSongLink(info))!;
      expect((rt.meta as MusicInfoMetaKg).hash, 'FH');
    });

    test('link shape is flocmusic://song with v + d', () {
      final link = encodeSongLink(
        _song(
          const MusicInfoMetaOnline(
            songId: 's',
            albumName: 'a',
            qualities: [],
          ),
          MusicSource.kw,
        ),
      );
      final uri = Uri.parse(link);
      expect(uri.scheme, kShareScheme);
      expect(uri.host, kShareSongHost);
      expect(uri.queryParameters['v'], '$kShareLinkVersion');
      expect(uri.queryParameters['d'], isNotEmpty);
    });
  });

  group('decodeSongLink rejects junk', () {
    test('non-floc scheme → null', () {
      expect(decodeSongLink('https://example.com/song?d=abc'), isNull);
    });

    test('wrong host → null', () {
      expect(decodeSongLink('flocmusic://playlist?v=1&d=abc'), isNull);
    });

    test('missing payload → null', () {
      expect(decodeSongLink('flocmusic://song?v=1'), isNull);
    });

    test('corrupt payload → null', () {
      expect(decodeSongLink('flocmusic://song?v=1&d=not-base64-gzip'), isNull);
    });

    test('future link version → null', () {
      expect(decodeSongLink('flocmusic://song?v=999&d=abc'), isNull);
    });

    test('arbitrary text → null', () {
      expect(decodeSongLink('hello world'), isNull);
    });
  });

  group('encodeSongToken / extractSongLink (clipboard 口令)', () {
    final song = _song(
      const MusicInfoMetaOnline(
        songId: 'songid',
        albumName: '十一月的萧邦',
        picUrl: 'https://pic.example/x.jpg',
        qualities: [],
      ),
      MusicSource.wy,
    );

    test('token carries a friendly header + the machine link', () {
      final token = encodeSongToken(song);
      expect(token, contains(song.name));
      expect(token, contains(song.singer));
      expect(token, contains(encodeSongLink(song)));
    });

    test('extractSongLink round-trips the whole token block', () {
      final rt = extractSongLink(encodeSongToken(song))!;
      expect(rt.id, song.id);
      expect(rt.name, song.name);
      expect(rt.source, song.source);
    });

    test('pulls the link out of surrounding chat noise', () {
      final pasted =
          '快听这首！${encodeSongLink(song)} 🎧 听完跟我说哈哈';
      final rt = extractSongLink(pasted)!;
      expect(rt.id, song.id);
    });

    test('extracts the link from a multi-line token block', () {
      final token = encodeSongToken(song);
      expect(token.contains('\n'), isTrue);
      expect(extractSongLink(token)!.id, song.id);
    });

    test('no floc link in the text → null', () {
      expect(extractSongLink('就是一段普通聊天，没有口令'), isNull);
      expect(extractSongLink(''), isNull);
    });

    test('containsSongLink mirrors extractSongLink presence', () {
      expect(containsSongLink(encodeSongToken(song)), isTrue);
      expect(containsSongLink('nothing here'), isFalse);
    });
  });
}
