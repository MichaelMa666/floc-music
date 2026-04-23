import 'dart:convert';

import '../types.dart';

/// Serializes / deserializes [MusicInfo] for drift storage.
///
/// Shape is versioned by `v` — bump when adding new fields so the reader can
/// reject or migrate old rows. Sealed meta subtypes are tagged by
/// `meta.kind`. Every source-specific field is preserved so we can rehydrate
/// lyric / pic lookups that depend on e.g. kg's hash or mg's copyrightId.
const int _schemaVersion = 1;

Map<String, dynamic> musicInfoToJson(MusicInfo info) => {
  'v': _schemaVersion,
  'id': info.id,
  'name': info.name,
  'singer': info.singer,
  'source': info.source.code,
  'interval_ms': info.interval?.inMilliseconds,
  'meta': _metaToJson(info.meta),
};

MusicInfo musicInfoFromJson(Map<String, dynamic> json) {
  final source = MusicSourceX.fromCode(json['source'] as String);
  if (source == null) {
    throw FormatException('unknown source: ${json['source']}');
  }
  final intervalMs = json['interval_ms'] as int?;
  return MusicInfo(
    id: json['id'] as String,
    name: json['name'] as String,
    singer: json['singer'] as String,
    source: source,
    interval: intervalMs == null ? null : Duration(milliseconds: intervalMs),
    meta: _metaFromJson(json['meta'] as Map<String, dynamic>),
  );
}

String encodeMusicInfo(MusicInfo info) => jsonEncode(musicInfoToJson(info));

MusicInfo decodeMusicInfo(String raw) =>
    musicInfoFromJson(jsonDecode(raw) as Map<String, dynamic>);

Map<String, dynamic> _metaToJson(MusicInfoMeta meta) {
  switch (meta) {
    case MusicInfoMetaOnline():
      return {
        'kind': 'online',
        'songId': meta.songId,
        'albumName': meta.albumName,
        'picUrl': meta.picUrl,
        'albumId': meta.albumId,
        'qualities': _qualitiesToJson(meta.qualities),
      };
    case MusicInfoMetaKg():
      return {
        'kind': 'kg',
        'songId': meta.songId,
        'albumName': meta.albumName,
        'picUrl': meta.picUrl,
        'albumId': meta.albumId,
        'qualities': _qualitiesToJson(meta.qualities),
        'hash': meta.hash,
      };
    case MusicInfoMetaTx():
      return {
        'kind': 'tx',
        'songId': meta.songId,
        'albumName': meta.albumName,
        'picUrl': meta.picUrl,
        'albumId': meta.albumId,
        'qualities': _qualitiesToJson(meta.qualities),
        'strMediaMid': meta.strMediaMid,
        'innerSongId': meta.innerSongId,
        'albumMid': meta.albumMid,
      };
    case MusicInfoMetaMg():
      return {
        'kind': 'mg',
        'songId': meta.songId,
        'albumName': meta.albumName,
        'picUrl': meta.picUrl,
        'albumId': meta.albumId,
        'qualities': _qualitiesToJson(meta.qualities),
        'copyrightId': meta.copyrightId,
        'lrcUrl': meta.lrcUrl,
        'mrcUrl': meta.mrcUrl,
        'trcUrl': meta.trcUrl,
      };
  }
}

MusicInfoMeta _metaFromJson(Map<String, dynamic> json) {
  final kind = json['kind'] as String;
  final songId = json['songId'] as String;
  final albumName = json['albumName'] as String;
  final picUrl = json['picUrl'] as String?;
  final albumId = json['albumId'] as String?;
  final qualities = _qualitiesFromJson(json['qualities'] as List?);
  switch (kind) {
    case 'kg':
      return MusicInfoMetaKg(
        songId: songId,
        albumName: albumName,
        hash: json['hash'] as String,
        picUrl: picUrl,
        albumId: albumId,
        qualities: qualities,
      );
    case 'tx':
      return MusicInfoMetaTx(
        songId: songId,
        albumName: albumName,
        strMediaMid: json['strMediaMid'] as String,
        innerSongId: json['innerSongId'] as int?,
        albumMid: json['albumMid'] as String?,
        albumId: albumId,
        picUrl: picUrl,
        qualities: qualities,
      );
    case 'mg':
      return MusicInfoMetaMg(
        songId: songId,
        albumName: albumName,
        copyrightId: json['copyrightId'] as String,
        lrcUrl: json['lrcUrl'] as String?,
        mrcUrl: json['mrcUrl'] as String?,
        trcUrl: json['trcUrl'] as String?,
        picUrl: picUrl,
        albumId: albumId,
        qualities: qualities,
      );
    case 'online':
    default:
      return MusicInfoMetaOnline(
        songId: songId,
        albumName: albumName,
        picUrl: picUrl,
        albumId: albumId,
        qualities: qualities,
      );
  }
}

List<Map<String, dynamic>> _qualitiesToJson(List<MusicQuality> qualities) => [
  for (final q in qualities)
    {
      'quality': q.quality.code,
      'formattedSize': q.formattedSize,
      'hash': q.hash,
    },
];

List<MusicQuality> _qualitiesFromJson(List? raw) {
  if (raw == null) return const [];
  final out = <MusicQuality>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final code = item['quality'] as String?;
    if (code == null) continue;
    final q = QualityX.fromCode(code);
    if (q == null) continue;
    out.add(
      MusicQuality(
        quality: q,
        formattedSize: item['formattedSize'] as String?,
        hash: item['hash'] as String?,
      ),
    );
  }
  return out;
}
