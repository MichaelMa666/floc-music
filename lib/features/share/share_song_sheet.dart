import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../music_sdk/types.dart';
import '../shared/song_pic_provider.dart';
import '../shared/song_row.dart' show SourceBadge;
import 'share_codec.dart';

/// Bottom sheet that turns a single song into a shareable 口令.
///
/// Tapping 复制口令 copies a short text block (song header + a `flocmusic://`
/// link) to the clipboard — ready to paste into any chat. A friend who has
/// floc_music just opens the app; it reads the clipboard and offers to play.
Future<void> showShareSongSheet(BuildContext context, MusicInfo song) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => _ShareSongSheet(song: song),
  );
}

class _ShareSongSheet extends ConsumerWidget {
  final MusicInfo song;
  const _ShareSongSheet({required this.song});

  Future<void> _copyToken(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: encodeSongToken(song)));
    if (!context.mounted) return;
    Navigator.of(context).maybePop();
    FlocToast.show(context, message: '口令已复制，去粘贴给好友吧');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picUrl = ref.watch(songPicUrlProvider(song)).valueOrNull;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.5, 1.0],
                  colors: [kPlayerBgTop, kPlayerBgMid, kPlayerBgBottom],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Cover(url: picUrl, size: 120),
                  const SizedBox(height: 18),
                  Text(
                    song.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: kTextPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    song.singer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0x99161718),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SourceBadge(source: song.source),
                  const SizedBox(height: 22),
                  const Icon(Icons.content_paste_go_outlined,
                      color: kAccent, size: 30),
                  const SizedBox(height: 10),
                  const Text(
                    '复制口令发给好友\n对方打开 floc music 即可收听',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0x99161718),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SheetButton(
              icon: Icons.copy_rounded,
              label: '复制口令',
              filled: true,
              onTap: () => _copyToken(context),
            ),
            const SizedBox(height: 8),
            _SheetButton(
              icon: null,
              label: '取消',
              filled: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final String? url;
  final double size;
  const _Cover({required this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: kChipBg,
      child: Icon(Icons.music_note, color: kTextTertiary, size: size * 0.4),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33281E3C),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: url == null || url!.isEmpty
            ? placeholder
            : Image.network(
                url!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool filled;
  final VoidCallback? onTap;
  const _SheetButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : kAccent;
    return Material(
      color: filled ? kAccent : const Color(0xEEFFFFFF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: filled ? 15 : 17,
                  fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
