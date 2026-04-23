import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import '../player/play_url_resolver.dart';

/// Plan M7: "播放时优先读本地已下载文件". A thin layer in front of
/// [PlayUrlResolver] that short-circuits to `file://` when the song has a
/// completed download row; otherwise delegates to the proxy resolver.
class LocalFirstResolver implements PlayUrlResolver {
  final PlayUrlResolver delegate;
  final DownloadDao dao;

  const LocalFirstResolver({required this.delegate, required this.dao});

  @override
  Future<ResolvedUrl> resolve(
    MusicInfo song,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    final existing = await dao.findBySongKey(song.id);
    if (existing != null &&
        existing.status == DownloadStatus.done &&
        existing.localPath != null &&
        await File(existing.localPath!).exists()) {
      return ResolvedUrl(
        info: song,
        url: MusicUrlInfo(
          id: song.id,
          url: Uri.file(existing.localPath!).toString(),
          quality: existing.quality,
        ),
      );
    }
    return delegate.resolve(song, quality, cancel: cancel);
  }
}
