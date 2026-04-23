import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import '../player/play_url_resolver.dart';

/// Simple FIFO download scheduler with a concurrency cap.
///
/// Plan M7:
///   - 单曲下载（长按菜单 + 播放页按钮）
///   - 下载状态图标（未下载 / 圆环进度 / 已下载）
///   - 缓存大小计算与清理、默认 500MB 上限超出提示 (cap check in
///     features/settings/cache_manager.dart)
///   - 并发 ≤ 3
class DownloadScheduler {
  final Dio dio;
  final DownloadDao dao;
  final PlayUrlResolver resolver;
  final Directory downloadsDir;
  final int maxConcurrent;

  int _active = 0;
  final List<String> _queue = [];

  DownloadScheduler({
    required this.dio,
    required this.dao,
    required this.resolver,
    required this.downloadsDir,
    this.maxConcurrent = 2,
  });

  /// Enqueue [info] for download. Replaces any existing row so a retry of a
  /// failed download re-fetches from scratch.
  Future<void> enqueue(MusicInfo info, Quality quality) async {
    await dao.enqueue(info, quality);
    if (!_queue.contains(info.id)) _queue.add(info.id);
    _pump();
  }

  /// Cancel a download that hasn't completed. If it's currently active we
  /// let the Dio download future reach its cancellation error on next tick;
  /// if it's queued we just drop the id.
  Future<void> cancel(String songKey) async {
    _queue.remove(songKey);
    await dao.remove(songKey);
  }

  void _pump() {
    while (_active < maxConcurrent && _queue.isNotEmpty) {
      final key = _queue.removeAt(0);
      _active += 1;
      _run(key).whenComplete(() {
        _active -= 1;
        _pump();
      });
    }
  }

  Future<void> _run(String songKey) async {
    final row = await dao.findBySongKey(songKey);
    if (row == null) return;
    final cancel = CancelToken();
    try {
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }
      final resolved = await resolver.resolve(row.info, row.quality, cancel: cancel);
      final path =
          '${downloadsDir.path}/${_safeName('${row.info.source.code}_${row.info.meta.songId}_${row.quality.code}.m4a')}';
      await dio.download(
        resolved.url.url,
        path,
        cancelToken: cancel,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            dao.updateProgress(songKey, received, total);
          }
        },
        options: Options(
          headers: const {'User-Agent': 'floc_music/1.0'},
          responseType: ResponseType.bytes,
        ),
      );
      final file = File(path);
      final size = await file.length();
      await dao.markDone(songKey, path, size);
    } on MusicUrlException catch (e) {
      await dao.markFailed(songKey, 'URL 获取失败: $e');
    } on DioException catch (e) {
      await dao.markFailed(songKey, CancelToken.isCancel(e) ? 'cancelled' : e.toString());
    } catch (e) {
      await dao.markFailed(songKey, e.toString());
    }
  }

  String _safeName(String raw) => raw.replaceAll(RegExp(r'[^A-Za-z0-9_.\-]'), '_');
}
