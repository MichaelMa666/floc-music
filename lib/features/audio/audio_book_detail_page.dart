import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import 'audio_player_page.dart';
import 'audio_providers.dart';
import 'audiobook_models.dart';
import 'audiobook_source.dart';

/// Audiobook detail: cover + intro + a lazily-paged episode list (50 at a
/// time, more on scroll — a 1000+ episode book never blocks). 收藏 saves the
/// book metadata for resumable playback; tapping an episode plays it now.
class AudioBookDetailPage extends ConsumerStatefulWidget {
  final AudioBook initialBook;
  const AudioBookDetailPage({required this.initialBook, super.key});

  @override
  ConsumerState<AudioBookDetailPage> createState() =>
      _AudioBookDetailPageState();
}

class _AudioBookDetailPageState extends ConsumerState<AudioBookDetailPage> {
  AudioBook _book = const AudioBook(id: '', name: '');
  final List<AudioEpisode> _episodes = [];
  int _nextPage = 1;
  bool _loadingPage = false;
  bool _detailReady = false;
  String? _error;

  int get _total => _book.totalEpisodes ?? 0;
  bool get _hasMore => _total == 0 || _episodes.length < _total;

  /// The source backing this book (ting39 / ting55).
  AudiobookSource get _src => ref.read(audiobookSourcesProvider).forBook(_book);

  @override
  void initState() {
    super.initState();
    _book = widget.initialBook;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      // Always refetch detail: we need the total count (and, for ting39, a
      // fresh chapter-directory token), neither of which is persisted.
      final detail = await _src.bookDetail(_book.id);
      if (!mounted) return;
      setState(() {
        _book = _merge(detail, widget.initialBook);
        _detailReady = true;
      });
      await _loadMore();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detailReady = true;
        _error = _msg(e);
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingPage || !_hasMore || !_detailReady) return;
    // ting39 can't page its chapter list without a fresh dir token; ting55
    // lists everything inline and needs no token.
    if (_src.needsDirToken && _book.dirPath == null) return;
    setState(() => _loadingPage = true);
    try {
      final eps = await _src.episodePage(_book, _nextPage);
      if (!mounted) return;
      setState(() {
        _episodes.addAll(eps);
        _nextPage++;
        _loadingPage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingPage = false;
        _error ??= _msg(e);
      });
    }
  }

  String _msg(Object e) => e is AudiobookException ? e.message : '加载失败';

  AudioBook _merge(AudioBook detail, AudioBook fallback) => detail.copyWith(
    cover: detail.cover ?? fallback.cover,
    intro: (detail.intro?.isNotEmpty ?? false) ? detail.intro : fallback.intro,
    author: detail.author ?? fallback.author,
  );

  Future<void> _toggleSave() async {
    final dao = ref.read(audioBookmarkDaoProvider);
    final saved = await dao.findByBookId(_book.key);
    if (!mounted) return;
    if (saved != null) {
      await dao.remove(_book.key);
      if (!mounted) return;
      FlocToast.show(context, message: '已取消收藏');
    } else {
      await dao.save(_book);
      if (!mounted) return;
      FlocToast.show(context, message: '已收藏《${_book.name}》');
    }
  }

  void _play(AudioEpisode episode) {
    ref.read(audioBookPlayerProvider).playEpisode(_book, episode);
    openAudioPlayerPage(context);
  }

  Future<void> _cacheNext() async {
    if (!_detailReady) return;
    final now = ref.read(audioBookPlayerProvider).nowPlaying;
    final start = now?.book.key == _book.key ? now!.index : 0;
    final count = await ref
        .read(audioCacheManagerProvider)
        .cacheNext(
          _book,
          startIndex: start,
          totalEpisodes: _total,
          known: _episodes,
        );
    if (!mounted) return;
    FlocToast.show(
      context,
      message: count > 0 ? '已缓存 $count 集，可离线播放' : '没有新增缓存',
      icon: count > 0 ? Icons.offline_pin : Icons.info_outline,
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240) {
      _loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final saved =
        ref.watch(isAudioBookSavedProvider(_book.key)).valueOrNull ?? false;
    final cacheEntries =
        ref.watch(audioBookCacheProvider(_book.key)).valueOrNull ?? const [];
    final cacheByCid = {for (final row in cacheEntries) row.episode.cid: row};
    final caching = ref.watch(audioBookCachingProvider(_book.key));
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: Text(
          _book.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: kTextPrimary),
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _header(
                saved,
                caching,
                cacheEntries
                    .where((e) => e.status == AudioCacheStatus.done)
                    .length,
              ),
            ),
            if (_error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      '加载失败：$_error',
                      style: const TextStyle(color: kDanger),
                    ),
                  ),
                ),
              ),
            _episodeHeaderSliver(),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _EpisodeRow(
                  title: _episodes[i].title,
                  cache: cacheByCid[_episodes[i].cid],
                  onTap: () => _play(_episodes[i]),
                ),
                childCount: _episodes.length,
              ),
            ),
            if (_loadingPage || (!_detailReady && _error == null))
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _header(bool saved, bool caching, int cachedCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: _book.cover == null || _book.cover!.isEmpty
                      ? Container(
                          color: kChipBg,
                          child: const Icon(
                            Icons.menu_book,
                            size: 40,
                            color: kTextTertiary,
                          ),
                        )
                      : Image.network(
                          _book.cover!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: kChipBg,
                            child: const Icon(
                              Icons.menu_book,
                              size: 40,
                              color: kTextTertiary,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _book.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: kTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (_book.author != null)
                      Text(
                        '演播：${_book.author}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: kTextSecondary,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _PrimaryButton(
                          icon: Icons.play_arrow,
                          label: '播放',
                          filled: true,
                          onTap: _episodes.isEmpty
                              ? null
                              : () => _play(_episodes.first),
                        ),
                        const SizedBox(width: 10),
                        _PrimaryButton(
                          icon: saved ? Icons.favorite : Icons.favorite_border,
                          label: saved ? '已收藏' : '收藏',
                          filled: false,
                          onTap: _detailReady ? _toggleSave : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: caching
                  ? () => ref.read(audioCacheManagerProvider).cancel(_book.key)
                  : (_detailReady ? _cacheNext : null),
              icon: caching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_for_offline_outlined, size: 19),
              label: Text(
                caching
                    ? '正在缓存，点此停止'
                    : cachedCount > 0
                    ? '缓存后10集 · 已缓存 $cachedCount 集'
                    : '缓存后10集',
              ),
            ),
          ),
          if (_book.intro != null && _book.intro!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              _book.intro!,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: kTextSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _episodeHeaderSliver() {
    final countLabel = _total > 0
        ? '共 $_total 集'
        : (_episodes.isEmpty ? '' : '已加载 ${_episodes.length}');
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              '选集',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: kAccent,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              countLabel,
              style: const TextStyle(fontSize: 13, color: kTextSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  final String title;
  final AudioEpisodeCacheEntry? cache;
  final VoidCallback onTap;
  const _EpisodeRow({
    required this.title,
    required this.cache,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, color: kTextPrimary),
              ),
            ),
            if (cache?.status == AudioCacheStatus.done)
              const Icon(Icons.offline_pin, size: 20, color: kAccent)
            else if (cache?.status == AudioCacheStatus.downloading ||
                cache?.status == AudioCacheStatus.queued)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(
                Icons.play_circle_outline,
                size: 22,
                color: kTextTertiary,
              ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback? onTap;
  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final fg = filled ? Colors.white : kAccent;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.5 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: filled ? kAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kAccent, width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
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
