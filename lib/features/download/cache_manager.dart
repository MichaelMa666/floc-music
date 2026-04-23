import 'dart:io';

import '../../core/storage/database.dart';

/// Plain-old cache utilities: compute total size, wipe everything, drop a
/// single entry. [DownloadScheduler] writes entries; this reads them.
class CacheManager {
  static const int defaultCapBytes = 500 * 1024 * 1024; // 500 MB

  final DownloadDao dao;
  final Directory downloadsDir;

  const CacheManager({required this.dao, required this.downloadsDir});

  /// Sum of bytes across all completed downloads, as recorded in the DB.
  /// Returns 0 on any DB error — the settings page will render "0 B" which
  /// is a safe fallback.
  Future<int> totalBytes() async {
    try {
      return await dao.totalBytesCached();
    } catch (_) {
      return 0;
    }
  }

  /// Wipe every downloaded file + their rows.
  Future<void> clearAll() async {
    final done = await dao.listDone();
    for (final entry in done) {
      final path = entry.localPath;
      if (path != null) {
        try {
          final file = File(path);
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
      await dao.remove(entry.info.id);
    }
  }

  /// Drop a single download (file + row).
  Future<void> clearOne(String songKey) async {
    final entry = await dao.findBySongKey(songKey);
    if (entry == null) return;
    final path = entry.localPath;
    if (path != null) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    await dao.remove(songKey);
  }

  /// Whether [totalBytes] exceeds the configured cap. UI surfaces a warning
  /// banner when this is true (plan spec: "超出上限时提示用户清理，不自动删除").
  Future<bool> exceedsCap({int capBytes = defaultCapBytes}) async {
    return await totalBytes() > capBytes;
  }
}
