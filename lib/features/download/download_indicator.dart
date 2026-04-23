import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// Download-state indicator shown to the right of a song row.
///
/// Icon semantics (matches ui-spec and user ask):
///   - 未下载    → cloud outline → "云端播放，点击下载"
///   - 排队中    → schedule
///   - 下载中    → circular progress ring
///   - 已下载    → download_done (check above underline, accent) → "本地播放"
///   - 失败      → error outline (red) → "点击重试"
class DownloadIndicator extends ConsumerWidget {
  final MusicInfo info;
  final Quality quality;
  final double size;

  const DownloadIndicator({
    required this.info,
    this.quality = Quality.q320k,
    this.size = 20,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(downloadStatusStreamProvider(info.id));
    final entry = async.valueOrNull;
    final downloader = ref.read(downloadSchedulerProvider);

    if (entry == null) {
      return _wrap(
        icon: Icons.cloud_outlined,
        color: kTextSecondary,
        tooltip: '云端播放 · 点击下载',
        onTap: () => downloader.enqueue(info, quality),
      );
    }

    switch (entry.status) {
      case DownloadStatus.queued:
        return _wrap(
          icon: Icons.schedule,
          color: kTextTertiary,
          tooltip: '排队中',
        );
      case DownloadStatus.downloading:
        return SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: entry.progress,
                strokeWidth: 2,
                color: kAccent,
              ),
            ),
          ),
        );
      case DownloadStatus.done:
        return _wrap(
          icon: Icons.download_done,
          color: kAccent,
          tooltip: '已下载 · 本地播放',
        );
      case DownloadStatus.failed:
        return _wrap(
          icon: Icons.error_outline,
          color: kDanger,
          tooltip: entry.errorMessage ?? '下载失败，点击重试',
          onTap: () => downloader.enqueue(info, quality),
        );
    }
  }

  /// Uniform 44×44 hit target with a centered Icon. Keeps tapability accessible
  /// without ListTile-style 48×48 padding from IconButton.
  Widget _wrap({
    required IconData icon,
    required Color color,
    String? tooltip,
    VoidCallback? onTap,
  }) {
    final child = SizedBox(
      width: 44,
      height: 44,
      child: Center(child: Icon(icon, size: size, color: color)),
    );
    final wrapped = tooltip == null
        ? child
        : Tooltip(message: tooltip, child: child);
    if (onTap == null) return wrapped;
    return InkResponse(
      onTap: onTap,
      radius: 22,
      child: wrapped,
    );
  }
}

/// Live download status for a given song key. Kept public so the player
/// page's action row can render the same state as the list indicator
/// without opening a sub-sheet.
final downloadStatusStreamProvider =
    StreamProvider.family<DownloadEntry?, String>((ref, songKey) {
  return ref.watch(downloadDaoProvider).watchBySongKey(songKey);
});
