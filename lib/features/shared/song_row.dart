import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../music_sdk/types.dart';
import '../download/download_indicator.dart';
import '../player/providers.dart';
import 'song_pic_provider.dart';

/// Standard song row — 64h, 44×44 cover, title + artist · source · duration,
/// optional trailing [DownloadIndicator], active-playing highlight (3px accent
/// left bar + accent title + `kPressed` background).
///
/// Shared between 搜索结果 list and 收藏夹详情 list so both stay visually
/// consistent. See docs/floc-music SongRow (components.jsx).
///
/// 搜索结果隐藏下载指示:用户在搜索时第一动作永远是"播放",右侧的云朵图标
/// 既容易误点也带偏视觉重心,所以搜索列表传 [showDownloadIndicator] = false。
class SongRow extends ConsumerWidget {
  final MusicInfo info;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showDownloadIndicator;

  const SongRow({
    required this.info,
    required this.onTap,
    this.onLongPress,
    this.showDownloadIndicator = true,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final interval = info.interval;
    final durStr = interval == null
        ? ''
        : '${interval.inMinutes.toString().padLeft(2, '0')}:'
            '${(interval.inSeconds % 60).toString().padLeft(2, '0')}';
    final queue = ref.watch(playbackQueueProvider).valueOrNull;
    final active = queue != null && queue.current.id == info.id;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        color: active ? kPressed : Colors.transparent,
        child: SizedBox(
          height: 64,
          child: Stack(
            children: [
              if (active)
                const Positioned(
                  left: 0,
                  top: 10,
                  bottom: 10,
                  child: SizedBox(
                    width: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: kAccent,
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 20, right: 16),
                child: Row(
                  children: [
                    _Thumb(info: info),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            info.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              color: active ? kAccent : kTextPrimary,
                              letterSpacing: -0.16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          DefaultTextStyle(
                            style: const TextStyle(
                              fontSize: 13,
                              color: kTextSecondary,
                            ),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    info.singer,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text('·'),
                                const SizedBox(width: 6),
                                SourceBadge(source: info.source),
                                if (durStr.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    durStr,
                                    style: const TextStyle(
                                      color: kTextTertiary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showDownloadIndicator) ...[
                      const SizedBox(width: 14),
                      IconTheme(
                        data: const IconThemeData(
                          color: kTextSecondary,
                          size: 20,
                        ),
                        child: DownloadIndicator(info: info),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends ConsumerWidget {
  final MusicInfo info;
  const _Thumb({required this.info});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const size = 44.0;
    const radius = 6.0;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kChipBg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: const Icon(Icons.music_note, color: kTextTertiary, size: 22),
    );
    final url = ref.watch(songPicUrlProvider(info)).valueOrNull;
    if (url == null || url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

/// Pill badge displaying the song's source code in the source's signature
/// pastel palette. See docs/floc-music SOURCE_META.
class SourceBadge extends StatelessWidget {
  final MusicSource source;
  const SourceBadge({required this.source, super.key});

  @override
  Widget build(BuildContext context) {
    final style = kSourceStyles[source.code] ??
        const SourceStyle(bg: kChipBg, fg: kTextSecondary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        source.code.toUpperCase(),
        style: TextStyle(
          color: style.fg,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          height: 1.4,
        ),
      ),
    );
  }
}

/// Standard separator to place between [SongRow]s in a ListView.separated —
/// thin hair-line indented past the 44 thumb + 32 left-gap = 76.
class SongRowDivider extends StatelessWidget {
  const SongRowDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 0.5,
      thickness: 0.5,
      color: kHair,
      indent: 76,
    );
  }
}
