import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../bootstrap/dependencies.dart';

/// Top 10 recent-played entries (UI carousel). Full list lives in the DAO.
final recentPlayedStreamProvider = StreamProvider<List<RecentEntry>>((ref) {
  final dao = ref.watch(recentPlayedDaoProvider);
  return dao.watchRecent(limit: 10);
});

/// Downloaded songs (status == done), newest-completed first. Surfaces in the
/// search-page idle state so a downloaded-but-uncollected song stays
/// discoverable without re-searching.
final downloadedSongsStreamProvider = StreamProvider<List<DownloadEntry>>((ref) {
  final dao = ref.watch(downloadDaoProvider);
  return dao.watchDone();
});

/// All user playlists, newest-first.
final playlistsStreamProvider = StreamProvider<List<PlaylistData>>((ref) {
  final dao = ref.watch(playlistDaoProvider);
  return dao.watchAll();
});

/// Songs inside a specific playlist.
final playlistSongsStreamProvider =
    StreamProvider.family<List<PlaylistEntry>, int>((ref, id) {
  final dao = ref.watch(playlistDaoProvider);
  return dao.watchSongs(id);
});

/// Which playlist ids already contain [songKey]. Used by the add-to-playlist
/// sheet to render check marks, and by the player page to decide whether to
/// show a filled or outlined heart ("已收藏" = in at least one playlist).
final playlistsContainingProvider =
    FutureProvider.family<Set<int>, String>((ref, songKey) {
  final dao = ref.watch(playlistDaoProvider);
  return dao.playlistsContaining(songKey);
});
