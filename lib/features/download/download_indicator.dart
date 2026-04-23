import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// Reactive "download state" icon next to a song tile.
///
/// States (matches ui-spec.md §六):
///   - no row       → outline download icon (tap = enqueue)
///   - queued       → pending icon
///   - downloading  → circular progress ring
///   - done         → filled download icon
///   - failed       → error icon (tap = re-enqueue)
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
    final async = ref.watch(_downloadStatusProvider(info.id));
    final entry = async.valueOrNull;
    final downloader = ref.read(downloadSchedulerProvider);

    if (entry == null) {
      return IconButton(
        icon: Icon(Icons.download_outlined, size: size),
        tooltip: '下载',
        onPressed: () => downloader.enqueue(info, quality),
      );
    }

    switch (entry.status) {
      case DownloadStatus.queued:
        return IconButton(
          icon: Icon(Icons.schedule, size: size),
          tooltip: '排队中',
          onPressed: null,
        );
      case DownloadStatus.downloading:
        return SizedBox(
          width: size + 20,
          height: size + 20,
          child: Center(
            child: SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: entry.progress,
                strokeWidth: 2,
              ),
            ),
          ),
        );
      case DownloadStatus.done:
        return IconButton(
          icon: Icon(Icons.download_done, size: size, color: Colors.green),
          tooltip: '已下载',
          onPressed: null,
        );
      case DownloadStatus.failed:
        return IconButton(
          icon: Icon(Icons.error_outline, size: size, color: Colors.redAccent),
          tooltip: entry.errorMessage ?? '下载失败，点击重试',
          onPressed: () => downloader.enqueue(info, quality),
        );
    }
  }
}

final _downloadStatusProvider =
    StreamProvider.family<DownloadEntry?, String>((ref, songKey) {
  return ref.watch(downloadDaoProvider).watchBySongKey(songKey);
});
