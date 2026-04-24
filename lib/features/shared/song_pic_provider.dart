import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// Lazy cover-art URL for a [MusicInfo]. Resolution order:
///   1. embedded `info.meta.picUrl` (wy / tx / mg searches ship this)
///   2. source-specific fetcher (KwPic / KgPic)
///   3. cross-source fallback via findMusic — any alternative with a cover
///
/// Cached per-id for the session so scrolling doesn't re-fetch. Returns
/// `null` when no cover is available anywhere; consumers fall back to a
/// placeholder glyph.
final songPicUrlProvider =
    FutureProvider.family<String?, MusicInfo>((ref, info) async {
  final embedded = info.meta.picUrl;
  if (embedded != null && embedded.isNotEmpty) return embedded;

  final sdk = ref.watch(musicSdkProvider);
  final source = sdk.sources[info.source];
  if (source == null) return null;

  try {
    final url = await source.getPicUrl(info);
    if (url != null && url.isNotEmpty) return url;
  } catch (_) {}

  try {
    final alts = await sdk.findMusic(info);
    for (final alt in alts) {
      final altUrl = alt.meta.picUrl;
      if (altUrl != null && altUrl.isNotEmpty) return altUrl;
    }
  } catch (_) {}

  return null;
});
