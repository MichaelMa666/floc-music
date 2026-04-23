import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../bootstrap/dependencies.dart';

/// Top 10 recent-played entries (UI carousel). Full list lives in the DAO.
final recentPlayedStreamProvider = StreamProvider<List<RecentEntry>>((ref) {
  final dao = ref.watch(recentPlayedDaoProvider);
  return dao.watchRecent(limit: 10);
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

/// Which playlist ids already contain [songKey]. Used by the "add to
/// playlist" bottom sheet to render check marks.
final playlistsContainingProvider =
    FutureProvider.family<Set<int>, String>((ref, songKey) {
  final dao = ref.watch(playlistDaoProvider);
  return dao.playlistsContaining(songKey);
});
