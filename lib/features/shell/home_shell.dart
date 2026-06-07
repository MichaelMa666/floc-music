import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../bootstrap/dependencies.dart';
import '../audio/audio_home.dart';
import '../player/mini_player.dart';
import '../player/player_page.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';

/// Search-as-home shell. Search and library are folded into a single page —
/// the gear button on the search header opens settings, while the idle search
/// state surfaces 最近播放 and 收藏夹 inline. Mini-player stays docked at the
/// bottom above the home indicator.
///
/// Also subscribes to download completions globally so the "下载完成" toast
/// fires no matter which page the user is on.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  StreamSubscription<List<DownloadEntry>>? _downloadsSub;
  Set<String> _seenDone = const {};
  Set<String> _seenFailed = const {};
  bool _primed = false;

  /// 0 = 音乐 (search-as-home), 1 = 有声 (TODO placeholder).
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Defer subscription to first frame so ref is usable.
    WidgetsBinding.instance.addPostFrameCallback((_) => _subscribe());
  }

  void _subscribe() {
    final dao = ref.read(downloadDaoProvider);
    _downloadsSub = dao.watchAll().listen(_onDownloadsChanged);
  }

  void _onDownloadsChanged(List<DownloadEntry> rows) {
    // First emission primes the "already known" sets so we don't spam toasts
    // for downloads completed in previous sessions.
    if (!_primed) {
      _seenDone = {
        for (final r in rows)
          if (r.status == DownloadStatus.done) r.info.id,
      };
      _seenFailed = {
        for (final r in rows)
          if (r.status == DownloadStatus.failed) r.info.id,
      };
      _primed = true;
      return;
    }

    for (final row in rows) {
      final id = row.info.id;
      if (row.status == DownloadStatus.done && !_seenDone.contains(id)) {
        _seenDone = {..._seenDone, id};
        _seenFailed = _seenFailed.where((e) => e != id).toSet();
        if (mounted) {
          FlocToast.show(context, message: '${row.info.name} 下载完成');
        }
      } else if (row.status == DownloadStatus.failed &&
          !_seenFailed.contains(id)) {
        _seenFailed = {..._seenFailed, id};
        if (mounted) {
          FlocToast.show(
            context,
            message: '${row.info.name} 下载失败',
            icon: Icons.error_outline,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _downloadsSub?.cancel();
    super.dispose();
  }

  void _openPlayer() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, _, _) => const PlayerPage(),
        transitionsBuilder: (_, anim, _, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          );
        },
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeTabBar(
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
              onOpenSettings: _openSettings,
            ),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  SearchPage(onOpenPlayer: _openPlayer),
                  const AudioHome(),
                ],
              ),
            ),
            MiniPlayer(onTap: _openPlayer),
          ],
        ),
      ),
    );
    // On Android, system-back at the root would call finish() and kill the
    // process (and with it the player). Intercept root-level pop and ask
    // the platform to just push us to the background instead.
    if (Platform.isAndroid) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          await _appChannel.invokeMethod('moveToBackground');
        },
        child: scaffold,
      );
    }
    return scaffold;
  }
}

/// Top-of-home segmented switch between 音乐 (search-as-home) and 有声.
/// iOS-style: two centered labels, the active one in accent + bold with a
/// short underline indicator.
class _HomeTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onOpenSettings;
  const _HomeTabBar({
    required this.index,
    required this.onChanged,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
      ),
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HomeTab(
                label: '音乐',
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              const SizedBox(width: 28),
              _HomeTab(
                label: '有声',
                selected: index == 1,
                onTap: () => onChanged(1),
              ),
            ],
          ),
          Positioned(
            right: 12,
            child: _CircleButton(
              icon: Icons.settings_outlined,
              onTap: onOpenSettings,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kChipBg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 20, color: kTextSecondary),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _HomeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? kTextPrimary : kTextSecondary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            height: 2.5,
            width: selected ? 20 : 0,
            decoration: BoxDecoration(
              color: kAccent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

const MethodChannel _appChannel = MethodChannel('floc_music/app');
