import 'package:flutter/material.dart';

import '../library/library_page.dart';
import '../player/mini_player.dart';
import '../player/player_page.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';

/// Top-tab shell (Search / My Library) with a persistent mini-player docked
/// at the bottom. Matches ui-spec.md §页面结构.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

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

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: '搜索'),
            Tab(text: '我的库'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '设置',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SettingsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                SearchPage(onOpenPlayer: _openPlayer),
                LibraryPage(onOpenPlayer: _openPlayer),
              ],
            ),
          ),
          MiniPlayer(onTap: _openPlayer),
        ],
      ),
    );
  }
}
