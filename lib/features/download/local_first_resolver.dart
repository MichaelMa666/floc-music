import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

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
        existing.localPath != null) {
      final file = File(existing.localPath!);
      if (await file.exists()) {
        // Guard against 0-byte / partial files the downloader may have left
        // behind after a crash — the DB still says "done" but the payload is
        // broken, so AVPlayer raises -11829 and the user hears nothing. If
        // the file is obviously bad, skip local and fall through to network.
        final size = await file.length();
        if (size > 0) {
          return ResolvedUrl(
            info: song,
            url: MusicUrlInfo(
              id: song.id,
              url: Uri.file(existing.localPath!).toString(),
              quality: existing.quality,
            ),
          );
        }
        if (kDebugMode) {
          debugPrint(
            '[local_first] skipping zero-byte file for ${song.id}: ${existing.localPath}',
          );
        }
      } else if (kDebugMode) {
        debugPrint(
          '[local_first] DB says done but file missing for ${song.id}: ${existing.localPath}',
        );
      }
    }
    return delegate.resolve(song, quality, cancel: cancel);
  }
}
