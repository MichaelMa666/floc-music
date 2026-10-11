import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import 'audio_book_detail_page.dart';
import 'audio_player_page.dart';
import 'audio_providers.dart';
import 'audiobook_models.dart';
import 'audiobook_source.dart';

/// 有声 tab home. Mirrors the music home: an inline search box at the top
/// (no separate search page) that swaps the body between the 收藏 shelf and
/// search results. A mini bar docks at the bottom while an audiobook is loaded.
class AudioHome extends ConsumerStatefulWidget {
  const AudioHome({super.key});

  @override
  ConsumerState<AudioHome> createState() => _AudioHomeState();
}

class _AudioHomeState extends ConsumerState<AudioHome> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _submitted;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String v) {
    final t = v.trim();
    if (t.isEmpty) return;
    setState(() => _submitted = t);
    _focus.unfocus();
  }

  void _clear() {
    _controller.clear();
    setState(() => _submitted = null);
  }

  void _open(AudioBook book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AudioBookDetailPage(initialBook: book)),
    );
  }

  void _resume(AudioBookmarkEntry entry) {
    final started = entry.started;
    ref
        .read(audioBookPlayerProvider)
        .open(
          entry.book,
          index: started ? entry.lastEpisodeIndex : 0,
          cid: started ? entry.lastEpisodeCid : null,
          title: entry.lastEpisodeTitle,
          total: entry.totalEpisodes,
          startAt: started ? entry.lastPosition : Duration.zero,
        );
    openAudioPlayerPage(context);
  }

  Future<void> _menu(AudioBookmarkEntry entry) async {
    final action = await showIOSActionSheet<String>(
      context: context,
      header: ActionSheetHeader(
        icon: Icons.menu_book,
        title: entry.book.name,
        subtitle: entry.book.author == null ? '有声书' : '演播：${entry.book.author}',
      ),
      actions: const [
        IOSActionSheetItem(
          icon: Icons.delete_outline,
          label: '取消收藏',
          value: 'remove',
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    if (action == 'remove') {
      await ref.read(audioBookmarkDaoProvider).remove(entry.book.key);
      if (!mounted) return;
      FlocToast.show(context, message: '已取消收藏');
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(audioNowPlayingProvider).valueOrNull;
    final hasText = _controller.text.isNotEmpty;

    return Column(
      children: [
        _SearchField(
          controller: _controller,
          focus: _focus,
          showClear: hasText,
          onChanged: (_) => setState(() {}),
          onSubmit: _submit,
          onClear: _clear,
        ),
        Expanded(
          child: _submitted == null
              ? _SavedShelf(onResume: _resume, onMenu: _menu)
              : _SearchResults(keyword: _submitted!, onOpen: _open),
        ),
        if (now != null)
          _AudioMiniBar(onTap: () => openAudioPlayerPage(context)),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final bool showClear;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClear;
  const _SearchField({
    required this.controller,
    required this.focus,
    required this.showClear,
    required this.onChanged,
    required this.onSubmit,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
      ),
      child: SizedBox(
        height: 36,
        child: TextField(
          controller: controller,
          focusNode: focus,
          style: const TextStyle(fontSize: 15, color: kTextPrimary),
          cursorColor: kAccent,
          cursorWidth: 1.5,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          onSubmitted: onSubmit,
          decoration: InputDecoration(
            hintText: '搜索有声书、小说',
            hintStyle: const TextStyle(color: kTextSecondary, fontSize: 15),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 10, right: 6),
              child: Icon(Icons.search, size: 17, color: kTextSecondary),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            suffixIcon: showClear
                ? Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: onClear,
                      child: Container(
                        width: 17,
                        height: 17,
                        decoration: const BoxDecoration(
                          color: kTextTertiary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 12, color: kBg),
                      ),
                    ),
                  )
                : null,
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            filled: true,
            fillColor: kChipBg,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }
}

// ---- 收藏 shelf -------------------------------------------------------------

class _SavedShelf extends ConsumerWidget {
  final void Function(AudioBookmarkEntry) onResume;
  final void Function(AudioBookmarkEntry) onMenu;
  const _SavedShelf({required this.onResume, required this.onMenu});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedAudioBooksProvider);
    return saved.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败：$e')),
      data: (entries) {
        if (entries.isEmpty) return const _Empty();
        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          children: [
            for (final entry in entries)
              _SavedRow(
                entry: entry,
                onTap: () => onResume(entry),
                onLongPress: () => onMenu(entry),
              ),
          ],
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.headphones, size: 48, color: kTextTertiary),
          SizedBox(height: 14),
          Text(
            '还没有收藏有声书',
            style: TextStyle(fontSize: 16, color: kTextSecondary),
          ),
          SizedBox(height: 6),
          Text(
            '上方搜索，进入详情后收藏',
            style: TextStyle(fontSize: 13, color: kTextTertiary),
          ),
        ],
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  final AudioBookmarkEntry entry;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _SavedRow({
    required this.entry,
    required this.onTap,
    required this.onLongPress,
  });

  String get _progress {
    final total = entry.totalEpisodes;
    final totalLabel = total > 0 ? '共 $total 集' : '';
    if (!entry.started) {
      return total > 0 ? '$totalLabel · 未开始' : '未开始';
    }
    final cur = '听到 第 ${entry.lastEpisodeIndex + 1} 集';
    return totalLabel.isEmpty ? cur : '$cur / $totalLabel';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
        ),
        child: Row(
          children: [
            _Cover(url: entry.book.cover, size: 60, icon: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.book.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _progress,
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.play_circle_fill, size: 30, color: kAccent),
          ],
        ),
      ),
    );
  }
}

// ---- search results ---------------------------------------------------------

class _SearchResults extends ConsumerWidget {
  final String keyword;
  final void Function(AudioBook) onOpen;
  const _SearchResults({required this.keyword, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(audioSearchProvider(keyword));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '搜索失败：${e is AudiobookException ? e.message : e}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: kDanger),
          ),
        ),
      ),
      data: (books) {
        if (books.isEmpty) return const Center(child: Text('没有结果'));
        return ListView.builder(
          itemCount: books.length,
          itemBuilder: (context, i) =>
              _ResultRow(book: books[i], onTap: () => onOpen(books[i])),
        );
      },
    );
  }
}

class _ResultRow extends StatelessWidget {
  final AudioBook book;
  final VoidCallback onTap;
  const _ResultRow({required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Cover(url: book.cover, size: 64, icon: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          book.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: kTextPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SourceTag(label: book.sourceLabel),
                    ],
                  ),
                  if (book.author != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '演播：${book.author}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kTextSecondary,
                      ),
                    ),
                  ],
                  if (book.intro != null && book.intro!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      book.intro!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: kTextTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny pill marking which site a search hit came from — the two sources often
/// carry the same title, so this keeps them distinguishable at a glance.
class _SourceTag extends StatelessWidget {
  final String label;
  const _SourceTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: kChipBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: kTextSecondary,
        ),
      ),
    );
  }
}

// ---- shared -----------------------------------------------------------------

class _Cover extends StatelessWidget {
  final String? url;
  final double size;
  final double icon;
  const _Cover({required this.url, required this.size, required this.icon});

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      color: kChipBg,
      child: Icon(Icons.menu_book, size: icon, color: kTextTertiary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null || url!.isEmpty
            ? placeholder()
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder(),
              ),
      ),
    );
  }
}

/// Docked mini bar for the audiobook player — reads the independent
/// [AudioBookPlayer] streams.
class _AudioMiniBar extends ConsumerWidget {
  final VoidCallback onTap;
  const _AudioMiniBar({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(audioNowPlayingProvider).valueOrNull;
    final playing = ref.watch(audioPlayingProvider).valueOrNull ?? false;
    if (now == null) return const SizedBox.shrink();
    final player = ref.read(audioBookPlayerProvider);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: const BoxDecoration(
          color: kGlassBg,
          border: Border(top: BorderSide(color: kHair, width: 0.5)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            _Cover(url: now.book.cover, size: 42, icon: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    now.book.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    now.episode.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                now.resolving
                    ? Icons.hourglass_empty
                    : (playing ? Icons.pause : Icons.play_arrow),
                color: kTextPrimary,
              ),
              onPressed: now.resolving ? null : player.togglePlay,
            ),
          ],
        ),
      ),
    );
  }
}
