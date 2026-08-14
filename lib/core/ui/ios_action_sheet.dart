import 'package:flutter/material.dart';

import '../../music_sdk/types.dart';
import '../theme/tokens.dart';

/// One selectable row in an iOS-style action sheet.
class IOSActionSheetItem<T> {
  final IconData icon;
  final String label;
  final T value;

  /// Red label/icon for irreversible actions (delete, etc).
  final bool destructive;

  const IOSActionSheetItem({
    required this.icon,
    required this.label,
    required this.value,
    this.destructive = false,
  });
}

/// iOS-style bottom action sheet. Matches the add-to-playlist sheet visuals:
///   - Two rounded translucent blocks with an 8pt gap
///   - Block 1: optional header widget + list of tappable action rows
///   - Block 2: "取消" button (accent color)
///
/// Returns the tapped item's value, or null if the user cancelled (tapped
/// outside or pressed 取消).
Future<T?> showIOSActionSheet<T>({
  required BuildContext context,
  Widget? header,
  required List<IOSActionSheetItem<T>> actions,
  String cancelLabel = '取消',
}) {
  return showModalBottomSheet<T?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (_) => _IOSActionSheet<T>(
      header: header,
      actions: actions,
      cancelLabel: cancelLabel,
    ),
  );
}

class _IOSActionSheet<T> extends StatelessWidget {
  final Widget? header;
  final List<IOSActionSheetItem<T>> actions;
  final String cancelLabel;

  const _IOSActionSheet({
    required this.header,
    required this.actions,
    required this.cancelLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main translucent block
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: const Color(0xEEF2F2F7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (header != null) ...[
                      header!,
                      const Divider(height: 0.5, color: kHair),
                    ],
                    for (var i = 0; i < actions.length; i++) ...[
                      _ActionRow(item: actions[i]),
                      if (i < actions.length - 1)
                        const Divider(height: 0.5, color: kHair),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Cancel block
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Material(
                color: const Color(0xEEFFFFFF),
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        cancelLabel,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: kAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow<T> extends StatelessWidget {
  final IOSActionSheetItem<T> item;
  const _ActionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.destructive ? kDanger : kTextPrimary;
    return InkWell(
      onTap: () => Navigator.of(context).maybePop(item.value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(fontSize: 15, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Song-preview header for action sheets. 40×40 thumbnail + title + singer.
///
/// Pass [caption] to prefix a small context line above the song (e.g.
/// "🎵 来自好友的分享" when a shared 口令 is recognized).
class SongActionSheetHeader extends StatelessWidget {
  final MusicInfo song;
  final String? caption;
  const SongActionSheetHeader({required this.song, this.caption, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (caption != null) ...[
            Text(
              caption!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kAccent,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              _Thumb(url: song.meta.picUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: kTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${song.singer} · ${song.source.displayName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String? url;
  const _Thumb({required this.url});

  @override
  Widget build(BuildContext context) {
    final size = 40.0;
    final placeholder = Container(
      width: size,
      height: size,
      color: kChipBg,
      child: const Icon(Icons.music_note, color: kTextTertiary, size: 20),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: url == null || url!.isEmpty
          ? placeholder
          : Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Reusable header widget for [showIOSActionSheet]. Renders an icon-titled
/// card at the top of the sheet's main block.
class ActionSheetHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const ActionSheetHeader({
    required this.icon,
    required this.title,
    this.subtitle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: kChipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: kTextSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: kTextPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
