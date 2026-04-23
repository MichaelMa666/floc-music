import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// 设置 page. Matches ui-spec.md §五.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  int _cacheBytes = 0;
  bool _loadingCache = true;

  @override
  void initState() {
    super.initState();
    _refreshCache();
  }

  Future<void> _refreshCache() async {
    setState(() => _loadingCache = true);
    final cm = ref.read(cacheManagerProvider);
    final bytes = await cm.totalBytes();
    if (!mounted) return;
    setState(() {
      _cacheBytes = bytes;
      _loadingCache = false;
    });
  }

  Future<void> _editText(
    String title,
    String initial,
    Future<void> Function(String) onSave,
  ) async {
    final ctrl = TextEditingController(text: initial);
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(isDense: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(ctrl.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null) return;
    await onSave(result);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final overLimit = _cacheBytes > settings.cacheCapBytes;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          if (overLimit)
            Container(
              color: Colors.orange.withValues(alpha: 0.18),
              padding: const EdgeInsets.all(12),
              child: Text(
                '缓存已超过上限 ${_fmtBytes(settings.cacheCapBytes)}，建议清理。',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          _section('缓存管理'),
          ListTile(
            title: const Text('当前缓存大小'),
            trailing: _loadingCache
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_fmtBytes(_cacheBytes)),
          ),
          ListTile(
            title: const Text('缓存上限'),
            subtitle: Text(_fmtBytes(settings.cacheCapBytes)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await _editText(
                '缓存上限 (MB)',
                (settings.cacheCapBytes ~/ (1024 * 1024)).toString(),
                (raw) async {
                  final mb = int.tryParse(raw.trim());
                  if (mb == null || mb <= 0) return;
                  await settings.setCacheCapBytes(mb * 1024 * 1024);
                },
              );
            },
          ),
          ListTile(
            title: const Text('清除缓存'),
            trailing: const Icon(Icons.delete_outline),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('清除缓存'),
                  content: const Text('会删除所有已下载的本地文件，确认？'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('取消'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('清除'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(cacheManagerProvider).clearAll();
                await _refreshCache();
              }
            },
          ),
          const Divider(height: 32),
          _section('音质 & 播放 URL 代理'),
          ListTile(
            title: const Text('默认音质'),
            subtitle: Text(settings.defaultQuality.code),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final pick = await showModalBottomSheet<Quality>(
                context: context,
                builder: (_) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final q in const [Quality.q128k, Quality.q320k])
                        ListTile(
                          title: Text(q.code),
                          trailing: settings.defaultQuality == q
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () => Navigator.of(context).pop(q),
                        ),
                    ],
                  ),
                ),
              );
              if (pick != null) {
                await settings.setDefaultQuality(pick);
                if (mounted) setState(() {});
              }
            },
          ),
          ListTile(
            title: const Text('API Base URL'),
            subtitle: Text(settings.apiBaseUrl),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editText(
              'API Base URL',
              settings.apiBaseUrl,
              settings.setApiBaseUrl,
            ),
          ),
          ListTile(
            title: const Text('Request Key'),
            subtitle: Text(settings.requestKey),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editText(
              'Request Key',
              settings.requestKey,
              settings.setRequestKey,
            ),
          ),
          const Divider(height: 32),
          _section('关于'),
          const ListTile(
            title: Text('floc_music'),
            subtitle: Text('个人多源音乐 app · 基于 lx-music 源解析思路'),
          ),
          const ListTile(
            title: Text('缓存上限默认值'),
            subtitle: Text('500 MB (超出仅提示，不自动删除)'),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
    ),
  );

  String _fmtBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit += 1;
    }
    return '${value.toStringAsFixed(2)} ${units[unit]}';
  }
}
