import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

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
      // iOS AVPlayer uses the file extension to pick a container parser. If
      // we save an MP3 stream as `.m4a`, it tries to parse MP4 boxes and
      // errors -11829. So: infer the extension from the URL path, then if
      // still unknown, sniff the first few magic bytes after the download
      // lands (see [_renameByMagic]).
      final baseName = _safeName(
        '${row.info.source.code}_${row.info.meta.songId}_${row.quality.code}',
      );
      final initialExt = _extFromUrl(resolved.url.url) ?? _extForQuality(row.quality);
      var path = '${downloadsDir.path}/$baseName$initialExt';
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
      final sniffed = await _renameByMagic(path, baseName);
      path = sniffed;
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

  /// Pull the path's extension if it's a known audio type; otherwise null so
  /// the caller can fall back to quality-based guess, then magic-byte sniff.
  String? _extFromUrl(String url) {
    final uri = Uri.tryParse(url);
    final path = uri?.path ?? '';
    final dot = path.lastIndexOf('.');
    if (dot < 0) return null;
    final ext = path.substring(dot).toLowerCase();
    const known = {'.mp3', '.m4a', '.aac', '.flac', '.wav', '.ogg'};
    return known.contains(ext) ? ext : null;
  }

  String _extForQuality(Quality q) => switch (q) {
    Quality.flac || Quality.flac24bit => '.flac',
    _ => '.mp3', // 128k / 320k usually come through as mp3
  };

  /// Inspect the first few bytes of [path] to pick the right extension, then
  /// rename the file in place. Returns the final path.
  /// Containers detected:
  ///   - ID3 / 0xFFFB / 0xFFF3 / 0xFFF2 → mp3
  ///   - ftyp (offset 4) → m4a/aac (MP4 container)
  ///   - fLaC → flac
  ///   - OggS → ogg
  Future<String> _renameByMagic(String path, String baseName) async {
    final file = File(path);
    if (!await file.exists()) return path;
    final raf = await file.open();
    Uint8List head;
    try {
      head = await raf.read(12);
    } finally {
      await raf.close();
    }
    final detected = _detectExt(head);
    if (detected == null) return path;
    final currentExt = path.substring(path.lastIndexOf('.'));
    if (currentExt == detected) return path;
    final newPath = '${downloadsDir.path}/$baseName$detected';
    await file.rename(newPath);
    return newPath;
  }

  String? _detectExt(Uint8List head) {
    if (head.length < 4) return null;
    // MP3: "ID3" tag or sync frame 0xFFFx
    if (head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33) return '.mp3';
    if (head[0] == 0xFF && (head[1] & 0xE0) == 0xE0) return '.mp3';
    // FLAC
    if (head[0] == 0x66 && head[1] == 0x4C && head[2] == 0x61 && head[3] == 0x43) {
      return '.flac';
    }
    // Ogg
    if (head[0] == 0x4F && head[1] == 0x67 && head[2] == 0x67 && head[3] == 0x53) {
      return '.ogg';
    }
    // MP4 / M4A — 'ftyp' at offset 4
    if (head.length >= 8 &&
        head[4] == 0x66 && head[5] == 0x74 && head[6] == 0x79 && head[7] == 0x70) {
      return '.m4a';
    }
    return null;
  }

  String _safeName(String raw) => raw.replaceAll(RegExp(r'[^A-Za-z0-9_.\-]'), '_');
}
