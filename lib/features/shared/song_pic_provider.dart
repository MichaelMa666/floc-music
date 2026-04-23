import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// Lazy cover-art URL for a [MusicInfo]. Some sources (kg, kw) don't include
/// a `picUrl` in their search response, so we fetch on demand via the
/// source's [Source.getPicUrl]. Cached per-id for the session so scrolling
/// the list doesn't re-fetch.
///
/// Returns `null` when no cover is available; consumers should fall back to
/// a placeholder glyph.
final songPicUrlProvider =
    FutureProvider.family<String?, MusicInfo>((ref, info) async {
  final embedded = info.meta.picUrl;
  if (embedded != null && embedded.isNotEmpty) {
    if (kDebugMode) {
      debugPrint(
        '[songPic] ${info.source.code}/${info.name} → embedded $embedded',
      );
    }
    return embedded;
  }

  final sdk = ref.watch(musicSdkProvider);
  final source = sdk.sources[info.source];
  if (source == null) return null;

  // Try the source's own pic endpoint first. For kg/kw this hits a
  // source-specific service; for wy/tx/mg the picUrl is usually embedded
  // and we already returned above.
  try {
    final url = await source.getPicUrl(info);
    if (url != null && url.isNotEmpty) {
      if (kDebugMode) {
        debugPrint(
          '[songPic] ${info.source.code}/${info.name} → fetched $url',
        );
      }
      return url;
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint(
        '[songPic] ${info.source.code}/${info.name} → native error: $e',
      );
    }
  }

  // Cross-source fallback: some sources (kw especially) don't reliably
  // expose covers for remixes/obscure tracks. Ask findMusic for the same
  // song on other platforms and reuse whichever cover comes back first.
  try {
    final alts = await sdk.findMusic(info);
    for (final alt in alts) {
      final altUrl = alt.meta.picUrl;
      if (altUrl != null && altUrl.isNotEmpty) {
        if (kDebugMode) {
          debugPrint(
            '[songPic] ${info.source.code}/${info.name} → via ${alt.source.code}: $altUrl',
          );
        }
        return altUrl;
      }
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint(
        '[songPic] ${info.source.code}/${info.name} → findMusic error: $e',
      );
    }
  }

  if (kDebugMode) {
    debugPrint(
      '[songPic] ${info.source.code}/${info.name} → (no cover anywhere)',
    );
  }
  return null;
});
