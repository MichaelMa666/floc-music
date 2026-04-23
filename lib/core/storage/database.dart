import 'dart:convert';

import 'package:drift/drift.dart';

import '../../music_sdk/internal/serialization.dart';
import '../../music_sdk/types.dart';

part 'database.g.dart';

/// Rolling log of the keywords the user has searched for.
///
/// The `keyword` column is unique so re-searching an existing term just
/// refreshes its `lastUsedAt` instead of creating a second row. The 15-entry
/// cap is enforced in [SearchHistoryDao.record] (not as a CHECK constraint)
/// so we can decide the policy without a migration.
class SearchHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().customConstraint('NOT NULL UNIQUE')();
  DateTimeColumn get lastUsedAt => dateTime()();

  @override
  String get tableName => 'search_history';
}

/// User-created playlists (收藏夹). Rename / delete via the DAO.
class Playlist extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  String get tableName => 'playlist';
}

/// Song membership within a playlist. The song is stored as a serialized
/// MusicInfo JSON blob (see internal/serialization.dart) so playlists survive
/// source-API changes without having to re-search.
class PlaylistSong extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().customConstraint('NOT NULL REFERENCES playlist(id) ON DELETE CASCADE')();
  TextColumn get songKey => text()();
  TextColumn get songJson => text()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  String get tableName => 'playlist_song';

  @override
  List<Set<Column>> get uniqueKeys => [
    {playlistId, songKey},
  ];
}

/// Most-recent-played songs. Keeps the newest 100 rows (trim policy in DAO).
class RecentPlayed extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get songKey => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get songJson => text()();
  DateTimeColumn get lastPlayedAt => dateTime()();

  @override
  String get tableName => 'recent_played';
}

@DriftDatabase(
  tables: [SearchHistory, Playlist, PlaylistSong, RecentPlayed],
  daos: [SearchHistoryDao, PlaylistDao, RecentPlayedDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // v1 → v2: add playlist / playlist_song / recent_played. Existing
      // search_history rows are untouched.
      if (from < 2) {
        await m.createTable(playlist);
        await m.createTable(playlistSong);
        await m.createTable(recentPlayed);
      }
    },
    beforeOpen: (details) async {
      // SQLite defaults FK-off per connection; we rely on ON DELETE CASCADE
      // for playlist → playlist_song cleanup.
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );
}

/// A song inside a playlist, with its JSON decoded to a MusicInfo.
class PlaylistEntry {
  final int rowId;
  final MusicInfo info;
  final DateTime addedAt;
  const PlaylistEntry({required this.rowId, required this.info, required this.addedAt});
}

/// Same for recent-played.
class RecentEntry {
  final int rowId;
  final MusicInfo info;
  final DateTime lastPlayedAt;
  const RecentEntry({required this.rowId, required this.info, required this.lastPlayedAt});
}

/// DAO for the 搜索历史 feature spec'd in docs/plan.md M3.
///
/// - record(keyword) — upserts a keyword to the top and trims to [maxEntries]
/// - watchRecent() — reactive stream of keywords, newest first
/// - remove / clear — user-triggered cleanup
@DriftAccessor(tables: [SearchHistory])
class SearchHistoryDao extends DatabaseAccessor<AppDatabase>
    with _$SearchHistoryDaoMixin {
  static const int maxEntries = 15;

  SearchHistoryDao(super.db);

  /// Record a search. Trims to the cap afterwards.
  ///
  /// Returns normally (no-op) when [keyword] is empty or whitespace-only —
  /// caller UIs shouldn't have to guard.
  Future<void> record(String keyword, {DateTime? now}) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    final ts = now ?? DateTime.now();
    await into(searchHistory).insert(
      SearchHistoryCompanion.insert(
        keyword: trimmed,
        lastUsedAt: ts,
      ),
      onConflict: DoUpdate(
        (_) => SearchHistoryCompanion(lastUsedAt: Value(ts)),
        target: [searchHistory.keyword],
      ),
    );
    await _trimToCap();
  }

  /// Stream of the most-recent keywords, newest first, capped at [maxEntries].
  Stream<List<String>> watchRecent() {
    return (select(searchHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)])
          ..limit(maxEntries))
        .map((row) => row.keyword)
        .watch();
  }

  /// One-shot read, same ordering as [watchRecent].
  Future<List<String>> listRecent() async {
    final rows = await (select(searchHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)])
          ..limit(maxEntries))
        .get();
    return [for (final r in rows) r.keyword];
  }

  Future<int> remove(String keyword) =>
      (delete(searchHistory)..where((t) => t.keyword.equals(keyword))).go();

  Future<int> clear() => delete(searchHistory).go();

  /// Keep only the [maxEntries] most-recent rows.
  ///
  /// Technique: find the timestamp of the row at offset=maxEntries (the first
  /// row we want to drop), then delete anything that old or older. Cheap and
  /// avoids loading every ID into memory.
  Future<void> _trimToCap() async {
    final boundary = await (select(searchHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)])
          ..limit(1, offset: maxEntries))
        .getSingleOrNull();
    if (boundary == null) return;
    await (delete(searchHistory)
          ..where(
            (t) => t.lastUsedAt.isSmallerOrEqualValue(boundary.lastUsedAt),
          ))
        .go();
  }
}

/// Playlist (收藏夹) CRUD + membership. Songs are stored as JSON blobs so
/// renames/removals on remote sources don't poison saved lists.
@DriftAccessor(tables: [Playlist, PlaylistSong])
class PlaylistDao extends DatabaseAccessor<AppDatabase>
    with _$PlaylistDaoMixin {
  PlaylistDao(super.db);

  // -- Playlist CRUD -------------------------------------------------------

  Future<PlaylistData> create(String name, {DateTime? now}) async {
    final created = now ?? DateTime.now();
    final id = await into(playlist).insert(
      PlaylistCompanion.insert(name: name.trim(), createdAt: created),
    );
    return PlaylistData(id: id, name: name.trim(), createdAt: created);
  }

  Future<int> rename(int id, String newName) =>
      (update(playlist)..where((t) => t.id.equals(id)))
          .write(PlaylistCompanion(name: Value(newName.trim())));

  Future<int> delete_(int id) =>
      (delete(playlist)..where((t) => t.id.equals(id))).go();

  Stream<List<PlaylistData>> watchAll() => (select(playlist)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();

  Future<PlaylistData?> findById(int id) =>
      (select(playlist)..where((t) => t.id.equals(id))).getSingleOrNull();

  // -- Song membership -----------------------------------------------------

  Future<void> addSong(int playlistId, MusicInfo info, {DateTime? now}) async {
    await into(playlistSong).insert(
      PlaylistSongCompanion.insert(
        playlistId: playlistId,
        songKey: info.id,
        songJson: jsonEncode(musicInfoToJson(info)),
        addedAt: now ?? DateTime.now(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<int> removeSong(int playlistId, String songKey) {
    return (delete(playlistSong)
          ..where((t) =>
              t.playlistId.equals(playlistId) & t.songKey.equals(songKey)))
        .go();
  }

  Stream<List<PlaylistEntry>> watchSongs(int playlistId) {
    return (select(playlistSong)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.desc(t.addedAt)]))
        .watch()
        .map(_decodeSongRows);
  }

  Future<List<PlaylistEntry>> listSongs(int playlistId) async {
    final rows = await (select(playlistSong)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.desc(t.addedAt)]))
        .get();
    return _decodeSongRows(rows);
  }

  /// Which playlists already contain [songKey]? Used by the "add to playlist"
  /// bottom sheet to show a checkbox state.
  Future<Set<int>> playlistsContaining(String songKey) async {
    final rows = await (select(playlistSong)
          ..where((t) => t.songKey.equals(songKey)))
        .get();
    return rows.map((r) => r.playlistId).toSet();
  }

  List<PlaylistEntry> _decodeSongRows(List<PlaylistSongData> rows) {
    final out = <PlaylistEntry>[];
    for (final r in rows) {
      try {
        out.add(
          PlaylistEntry(
            rowId: r.id,
            info: musicInfoFromJson(jsonDecode(r.songJson) as Map<String, dynamic>),
            addedAt: r.addedAt,
          ),
        );
      } catch (_) {
        // Skip corrupted rows rather than crashing the whole list.
      }
    }
    return out;
  }
}

/// Recent-played history. Capped at [maxEntries] rows; UI typically only
/// displays the first 10. record() is called by the player when a track
/// starts playing — dedupes by songKey so a repeated play bumps the row up
/// rather than doubling it.
@DriftAccessor(tables: [RecentPlayed])
class RecentPlayedDao extends DatabaseAccessor<AppDatabase>
    with _$RecentPlayedDaoMixin {
  static const int maxEntries = 100;

  RecentPlayedDao(super.db);

  Future<void> record(MusicInfo info, {DateTime? now}) async {
    final ts = now ?? DateTime.now();
    await into(recentPlayed).insert(
      RecentPlayedCompanion.insert(
        songKey: info.id,
        songJson: jsonEncode(musicInfoToJson(info)),
        lastPlayedAt: ts,
      ),
      onConflict: DoUpdate(
        (_) => RecentPlayedCompanion(
          songJson: Value(jsonEncode(musicInfoToJson(info))),
          lastPlayedAt: Value(ts),
        ),
        target: [recentPlayed.songKey],
      ),
    );
    await _trimToCap();
  }

  Stream<List<RecentEntry>> watchRecent({int limit = maxEntries}) {
    return (select(recentPlayed)
          ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
          ..limit(limit))
        .watch()
        .map(_decode);
  }

  Future<List<RecentEntry>> listRecent({int limit = maxEntries}) async {
    final rows = await (select(recentPlayed)
          ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
          ..limit(limit))
        .get();
    return _decode(rows);
  }

  Future<int> remove(String songKey) =>
      (delete(recentPlayed)..where((t) => t.songKey.equals(songKey))).go();

  Future<int> clear() => delete(recentPlayed).go();

  Future<void> _trimToCap() async {
    final boundary = await (select(recentPlayed)
          ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
          ..limit(1, offset: maxEntries))
        .getSingleOrNull();
    if (boundary == null) return;
    await (delete(recentPlayed)
          ..where((t) =>
              t.lastPlayedAt.isSmallerOrEqualValue(boundary.lastPlayedAt)))
        .go();
  }

  List<RecentEntry> _decode(List<RecentPlayedData> rows) {
    final out = <RecentEntry>[];
    for (final r in rows) {
      try {
        out.add(
          RecentEntry(
            rowId: r.id,
            info: musicInfoFromJson(jsonDecode(r.songJson) as Map<String, dynamic>),
            lastPlayedAt: r.lastPlayedAt,
          ),
        );
      } catch (_) {
        // Skip corrupted rows.
      }
    }
    return out;
  }
}
