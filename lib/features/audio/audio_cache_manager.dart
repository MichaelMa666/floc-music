import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/storage/database.dart';
import 'audiobook_models.dart';
import 'audiobook_source.dart';
import 'chunked_download.dart';

/// Small rolling offline buffer for audiobooks.
///
/// Downloads are started by hand; the player only triggers automatic fills when
/// the user has enabled them in Settings, and those only run on Wi-Fi. A manual fill ignores the transport so
/// the explicit “缓存后10集” action still works on tethering/cellular when the
/// user deliberately asks for it. Downloads are sequential to avoid hammering
/// the scraped sources and to keep background battery/network use predictable.
class AudioCacheManager {
  AudioCacheManager({
    required Dio dio,
    required AudiobookSources sources,
    required AudioEpisodeCacheDao dao,
    required Directory cacheDir,
    Connectivity? connectivity,
  }) : _dio = dio,
       _sources = sources,
       _dao = dao,
       _cacheDir = cacheDir,
       _connectivity = connectivity ?? Connectivity();

  static const int targetEpisodes = 10;
  static const int maxBytes = 200 * 1024 * 1024;

  final Dio _dio;
  final AudiobookSources _sources;
  final AudioEpisodeCacheDao _dao;
  final Directory _cacheDir;
  final Connectivity _connectivity;
  final Map<String, CancelToken> _active = {};
  final ValueNotifier<Set<String>> _activeBooks = ValueNotifier(const {});

  /// Keys of the books being downloaded right now.
  ValueListenable<Set<String>> get activeBooks => _activeBooks;

  /// Stop [bookKey]'s running download; finished episodes are kept.
  void cancel(String bookKey) => _active[bookKey]?.cancel();

  CancelToken? _begin(String bookKey) {
    if (_active.containsKey(bookKey)) return null;
    final token = _active[bookKey] = CancelToken();
    _activeBooks.value = _active.keys.toSet();
    return token;
  }

  void _end(String bookKey) {
    _active.remove(bookKey);
    _activeBooks.value = _active.keys.toSet();
  }

  Future<bool> get isOnWifi async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result.contains(ConnectivityResult.wifi) ||
          result.contains(ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  /// Cache [startIndex] and the following episodes, bounded by both ten items
  /// and the global 200MB rolling cache. Returns how many episodes are already
  /// available locally after this run.
  Future<int> cacheNext(
    AudioBook initialBook, {
    required int startIndex,
    required int totalEpisodes,
    Iterable<AudioEpisode> known = const [],
    bool automatic = false,
  }) async {
    if (automatic && !await isOnWifi) return 0;
    final cancelToken = _begin(initialBook.key);
    if (cancelToken == null) return 0;
    try {
      final src = _sources.forBook(initialBook);
      var book = initialBook;
      if ((src.needsDirToken && (book.dirPath?.isEmpty ?? true)) ||
          totalEpisodes <= 0) {
        final detail = await src.bookDetail(book.id);
        book = detail.copyWith(
          cover: detail.cover ?? book.cover,
          author: detail.author ?? book.author,
          intro: detail.intro ?? book.intro,
        );
      }
      final total = totalEpisodes > 0
          ? totalEpisodes
          : (book.totalEpisodes ?? 0);
      final end = total > 0
          ? (startIndex + targetEpisodes).clamp(0, total)
          : startIndex + targetEpisodes;
      final episodes = <int, AudioEpisode>{
        for (final episode in known) episode.index: episode,
      };

      for (var index = startIndex; index < end; index++) {
        if (episodes.containsKey(index)) continue;
        final page = src.pageForIndex(index);
        final pageEpisodes = await src.episodePage(book, page);
        for (final episode in pageEpisodes) {
          episodes[episode.index] = episode;
        }
      }

      var locallyAvailable = 0;
      for (var index = startIndex; index < end; index++) {
        if (cancelToken.isCancelled) break;
        final episode = episodes[index];
        if (episode == null || episode.cid.isEmpty) continue;
        final existing = await _dao.find(book.key, episode.cid);
        if (existing?.status == AudioCacheStatus.done &&
            await _exists(existing!.localPath)) {
          locallyAvailable++;
          continue;
        }
        if (await _dao.totalBytesCached() >= maxBytes) break;
        await _dao.enqueue(book, episode);
        if (await _download(book, episode, src, cancelToken)) {
          locallyAvailable++;
        }
        await _prune(except: AudioEpisodeCacheDao.key(book.key, episode.cid));
      }
      return locallyAvailable;
    } finally {
      _end(initialBook.key);
    }
  }

  Future<String?> localPath(AudioBook book, AudioEpisode episode) async {
    final entry = await _dao.find(book.key, episode.cid);
    if (entry?.status != AudioCacheStatus.done ||
        !await _exists(entry?.localPath)) {
      return null;
    }
    await _dao.touch(entry!.cacheKey);
    return entry.localPath;
  }

  /// Removes a cached episode that the platform audio decoder could not open.
  ///
  /// A completed download is not necessarily playable: an upstream CDN can
  /// return an HTML challenge/error body with a successful HTTP status, and a
  /// truncated file may still have reached the `done` state. Keeping that row
  /// would make every player retry select the same bad local file forever.
  Future<void> discard(AudioBook book, AudioEpisode episode) async {
    final entry = await _dao.find(book.key, episode.cid);
    if (entry == null) return;
    await _deleteFile(entry.localPath);
    await _dao.remove(entry.cacheKey);
  }

  /// Explicitly cache one episode selected from the episode sheet.
  /// Returns true when the episode is available locally after the call.
  Future<bool> cacheEpisode(AudioBook book, AudioEpisode episode) async {
    final existing = await _dao.find(book.key, episode.cid);
    if (existing?.status == AudioCacheStatus.done &&
        await _exists(existing?.localPath)) {
      return true;
    }
    final cancelToken = _begin(book.key);
    if (cancelToken == null) return false;
    try {
      await _dao.enqueue(book, episode);
      final downloaded = await _download(
        book,
        episode,
        _sources.forBook(book),
        cancelToken,
      );
      if (downloaded) {
        await _prune(except: AudioEpisodeCacheDao.key(book.key, episode.cid));
      }
      return downloaded;
    } finally {
      _end(book.key);
    }
  }

  Future<AudioEpisode?> episodeAt(String bookKey, int index) async =>
      (await _dao.findByIndex(bookKey, index))?.episode;

  Future<int> totalBytes() => _dao.totalBytesCached();

  Future<void> clearAll() async {
    final rows = await _dao.listDone();
    for (final row in rows) {
      await _deleteFile(row.localPath);
    }
    await _dao.clearRows();
  }

  Future<bool> _download(
    AudioBook book,
    AudioEpisode episode,
    AudiobookSource source,
    CancelToken cancelToken,
  ) async {
    final cacheKey = AudioEpisodeCacheDao.key(book.key, episode.cid);
    String? tempPath;
    try {
      if (!await _cacheDir.exists()) {
        await _cacheDir.create(recursive: true);
      }
      final url = await source
          .resolveAudioUrl(book.id, episode.cid)
          .timeout(const Duration(seconds: 30));
      final base = _safe('${book.key}_${episode.index}_${episode.cid}');
      final ext = _extensionFromUrl(url) ?? '.mp3';
      tempPath = '${_cacheDir.path}/$base$ext.part';
      // Awaited below so a late progress write can't overwrite `done`.
      var progressWrite = Future<void>.value();
      final sinceWrite = Stopwatch()..start();
      await downloadInChunks(
        _dio,
        url,
        tempPath,
        headers: {'User-Agent': 'floc_music/1.0', ...?source.downloadHeaders},
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (sinceWrite.elapsedMilliseconds < 500) return;
          sinceWrite.reset();
          progressWrite = _dao.updateProgress(cacheKey, received, total);
        },
      );
      await progressWrite;
      await _validateDownloadedFile(tempPath);
      final finalPath = await _finishFile(tempPath, base, ext);
      final bytes = await File(finalPath).length();
      await _dao.markDone(cacheKey, finalPath, bytes);
      return true;
    } catch (error) {
      if (tempPath != null) await _deleteFile(tempPath);
      if (cancelToken.isCancelled) {
        await _dao.remove(cacheKey);
      } else {
        await _dao.markFailed(cacheKey, error.toString());
      }
      return false;
    }
  }

  Future<void> _prune({required String except}) async {
    var total = await _dao.totalBytesCached();
    if (total <= maxBytes) return;
    for (final row in await _dao.listDone()) {
      if (row.cacheKey == except) continue;
      await _deleteFile(row.localPath);
      await _dao.remove(row.cacheKey);
      total -= row.bytes;
      if (total <= maxBytes) break;
    }
  }

  Future<bool> _exists(String? path) async {
    if (path == null || path.isEmpty) return false;
    try {
      return File(path).exists();
    } catch (_) {
      return false;
    }
  }

  Future<void> _deleteFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<String> _finishFile(
    String tempPath,
    String base,
    String fallbackExtension,
  ) async {
    final file = File(tempPath);
    final handle = await file.open();
    Uint8List head;
    try {
      head = await handle.read(12);
    } finally {
      await handle.close();
    }
    final ext = _detectExtension(head) ?? fallbackExtension;
    final finalPath = '${_cacheDir.path}/$base$ext';
    final old = File(finalPath);
    if (await old.exists()) await old.delete();
    await file.rename(finalPath);
    return finalPath;
  }

  Future<void> _validateDownloadedFile(String path) async {
    final file = File(path);
    final length = await file.length();
    if (length == 0) {
      throw const FormatException('下载的音频文件为空');
    }

    // CDN error/challenge pages are occasionally returned with HTTP 200.
    // Reject the unmistakable text payloads here instead of recording them as
    // playable audio. Do not require known audio magic: valid MP3/AAC streams
    // can begin with tags or container data we do not recognise yet.
    final handle = await file.open();
    Uint8List head;
    try {
      head = await handle.read(length < 256 ? length : 256);
    } finally {
      await handle.close();
    }
    final prefix = String.fromCharCodes(head).trimLeft().toLowerCase();
    if (prefix.startsWith('<!doctype html') ||
        prefix.startsWith('<html') ||
        prefix.startsWith('<?xml') ||
        prefix.startsWith('{"') ||
        prefix.startsWith('{\n') ||
        prefix.startsWith('[{')) {
      throw const FormatException('下载地址返回的不是音频内容');
    }
  }

  String? _extensionFromUrl(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final ext in const ['.mp3', '.m4a', '.aac', '.flac', '.ogg']) {
      if (path.endsWith(ext)) return ext;
    }
    return null;
  }

  String? _detectExtension(Uint8List head) {
    if (head.length < 4) return null;
    if (head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33) return '.mp3';
    if (head[0] == 0xff && (head[1] & 0xe0) == 0xe0) return '.mp3';
    if (head[0] == 0x66 &&
        head[1] == 0x4c &&
        head[2] == 0x61 &&
        head[3] == 0x43) {
      return '.flac';
    }
    if (head[0] == 0x4f &&
        head[1] == 0x67 &&
        head[2] == 0x67 &&
        head[3] == 0x53) {
      return '.ogg';
    }
    if (head.length >= 8 &&
        head[4] == 0x66 &&
        head[5] == 0x74 &&
        head[6] == 0x79 &&
        head[7] == 0x70) {
      return '.m4a';
    }
    return null;
  }

  String _safe(String raw) => raw.replaceAll(RegExp(r'[^A-Za-z0-9_.\-]'), '_');
}
