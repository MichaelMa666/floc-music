import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/internal/serialization.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _withMeta(MusicInfoMeta meta, MusicSource source) => MusicInfo(
  id: MusicInfo.buildId(source, meta.songId),
  name: 'the song',
  singer: 'artist',
  source: source,
  interval: const Duration(minutes: 3, seconds: 44),
  meta: meta,
);

void main() {
  group('round-trip', () {
    test('MusicInfoMetaOnline (kw/wy)', () {
      final info = _withMeta(
        const MusicInfoMetaOnline(
          songId: 'songid',
          albumName: 'alb',
          picUrl: 'https://pic.example/x.jpg',
          albumId: 'aid',
          qualities: [
            MusicQuality(quality: Quality.q128k, formattedSize: '3.1 MB'),
          ],
        ),
        MusicSource.wy,
      );
      final rt = decodeMusicInfo(encodeMusicInfo(info));
      expect(rt.id, info.id);
      expect(rt.name, info.name);
      expect(rt.singer, info.singer);
      expect(rt.source, info.source);
      expect(rt.interval, info.interval);
      final m = rt.meta as MusicInfoMetaOnline;
      expect(m.songId, 'songid');
      expect(m.picUrl, 'https://pic.example/x.jpg');
      expect(m.albumId, 'aid');
      expect(m.qualities, hasLength(1));
      expect(m.qualities.first.quality, Quality.q128k);
    });

    test('MusicInfoMetaKg (hash + per-quality hash)', () {
      final info = _withMeta(
        const MusicInfoMetaKg(
          songId: 'audioid',
          albumName: 'alb',
          hash: 'FH',
          albumId: 'aid',
          qualities: [
            MusicQuality(quality: Quality.q320k, formattedSize: '8M', hash: 'HQ'),
          ],
        ),
        MusicSource.kg,
      );
      final rt = decodeMusicInfo(encodeMusicInfo(info));
      final m = rt.meta as MusicInfoMetaKg;
      expect(m.hash, 'FH');
      expect(m.qualities.single.hash, 'HQ');
    });

    test('MusicInfoMetaTx (strMediaMid, innerSongId, albumMid)', () {
      final info = _withMeta(
        const MusicInfoMetaTx(
          songId: 'mid',
          albumName: 'alb',
          strMediaMid: 'media',
          innerSongId: 42,
          albumMid: 'abmid',
        ),
        MusicSource.tx,
      );
      final rt = decodeMusicInfo(encodeMusicInfo(info));
      final m = rt.meta as MusicInfoMetaTx;
      expect(m.strMediaMid, 'media');
      expect(m.innerSongId, 42);
      expect(m.albumMid, 'abmid');
    });

    test('MusicInfoMetaMg (copyrightId + lrc/mrc/trc urls)', () {
      final info = _withMeta(
        const MusicInfoMetaMg(
          songId: 'sid',
          albumName: 'alb',
          copyrightId: 'CPR',
          lrcUrl: 'l.example',
          mrcUrl: 'm.example',
          trcUrl: 't.example',
        ),
        MusicSource.mg,
      );
      final rt = decodeMusicInfo(encodeMusicInfo(info));
      final m = rt.meta as MusicInfoMetaMg;
      expect(m.copyrightId, 'CPR');
      expect(m.lrcUrl, 'l.example');
      expect(m.mrcUrl, 'm.example');
      expect(m.trcUrl, 't.example');
    });

    test('null interval round-trips', () {
      final info = MusicInfo(
        id: 'wy_x',
        name: 'n',
        singer: 's',
        source: MusicSource.wy,
        interval: null,
        meta: const MusicInfoMetaOnline(songId: 'x', albumName: ''),
      );
      expect(decodeMusicInfo(encodeMusicInfo(info)).interval, isNull);
    });
  });

  test('unknown source in payload throws', () {
    expect(
      () => decodeMusicInfo(
        '{"v":1,"id":"x","name":"n","singer":"s","source":"??","interval_ms":null,"meta":{"kind":"online","songId":"x","albumName":""}}',
      ),
      throwsFormatException,
    );
  });
}
