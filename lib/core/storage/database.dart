import 'dart:convert';

import 'package:drift/drift.dart';

import '../../features/audio/audiobook_models.dart';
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
  IntColumn get playlistId => integer().customConstraint(
    'NOT NULL REFERENCES playlist(id) ON DELETE CASCADE',
  )();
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

/// Downloaded songs.
///
/// status values:
///   - 'queued'      — waiting in the scheduler
///   - 'downloading' — bytes are flowing (bytes/totalBytes populated)
///   - 'done'        — localPath points at a real file
///   - 'failed'      — last attempt threw; errorMessage has the reason
class Download extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get songKey => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get songJson => text()();
  TextColumn get status => text()();
  TextColumn get qualityCode => text()();
  IntColumn get bytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().withDefault(const Constant(0))();
  TextColumn get localPath => text().nullable()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  String get tableName => 'downloads';
}

/// Saved audiobooks (有声收藏) plus per-book resume state.
///
/// Only book metadata + resume position is stored — NOT the episode list.
/// The full list is huge (1000+ rows) and unnecessary to persist: playback
/// needs just `(bookId, cid)`, and ting39's chapter-directory token rotates,
/// so the list is fetched lazily/windowed on open. Resume = last episode
/// index + its cid/title + that episode's playback offset.
class AudioBookmark extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get bookId => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get bookJson => text()();
  IntColumn get totalEpisodes => integer().withDefault(const Constant(0))();
  IntColumn get lastEpisodeIndex => integer().withDefault(const Constant(0))();
  TextColumn get lastEpisodeCid => text().nullable()();
  TextColumn get lastEpisodeTitle => text().nullable()();
  IntColumn get lastPositionMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get savedAt => dateTime()();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();

  @override
  String get tableName => 'audio_bookmark';
}

/// The most recently played audiobook, independent from 收藏.
///
/// This is deliberately a single-row table (`id = 1`). Listening to a book
/// must be resumable even when the user never added it to 收藏.
class AudioResume extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get bookJson => text()();
  IntColumn get totalEpisodes => integer().withDefault(const Constant(0))();
  IntColumn get episodeIndex => integer()();
  TextColumn get episodeCid => text()();
  TextColumn get episodeTitle => text()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'audio_resume';
}

/// Persisted audiobook episode metadata and optional downloaded audio file.
/// Metadata is kept even while queued/failed so an offline player still knows
/// which local episode comes next without refetching the remote directory.
class AudioEpisodeCache extends Table {
  TextColumn get cacheKey => text()();
  TextColumn get bookKey => text()();
  TextColumn get bookJson => text()();
  IntColumn get episodeIndex => integer()();
  TextColumn get episodeCid => text()();
  TextColumn get episodeTitle => text()();
  TextColumn get status => text()();
  IntColumn get bytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().withDefault(const Constant(0))();
  TextColumn get localPath => text().nullable()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get lastAccessedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cacheKey};

  @override
  String get tableName => 'audio_episode_cache';
}

@DriftDatabase(
  tables: [
    SearchHistory,
    Playlist,
    PlaylistSong,
    RecentPlayed,
    Download,
    AudioBookmark,
    AudioResume,
    AudioEpisodeCache,
  ],
  daos: [
    SearchHistoryDao,
    PlaylistDao,
    RecentPlayedDao,
    DownloadDao,
    AudioBookmarkDao,
    AudioResumeDao,
    AudioEpisodeCacheDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // v1 → v2: add playlist / playlist_song / recent_played.
      if (from < 2) {
        await m.createTable(playlist);
        await m.createTable(playlistSong);
        await m.createTable(recentPlayed);
      }
      // v2 → v3: add downloads table.
      if (from < 3) {
        await m.createTable(download);
      }
      // v3 → v4: add audiobook bookmarks (有声收藏 + 续播进度).
      if (from < 4) {
        await m.createTable(audioBookmark);
      }
      // v4 → v5: multi-source audiobooks. book_id becomes source-qualified
      // ('{source}_{id}') so ting39/#30 and ting55/#30 can't collide. Every
      // pre-v5 bookmark is a ting39 book, so prefix the raw ids in place. The
      // stored bookJson defaults source→'ting39' when decoded, so no JSON
      // rewrite is needed.
      if (from < 5) {
        await customStatement(
          "UPDATE audio_bookmark SET book_id = 'ting39_' || book_id "
          "WHERE book_id NOT LIKE 'ting39\\_%' ESCAPE '\\'",
        );
      }
      // v5 → v6: resume every played audiobook (not just 收藏) and persist
      // episode metadata/audio files for offline playback.
      if (from < 6) {
        await m.createTable(audioResume);
        await m.createTable(audioEpisodeCache);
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
  const PlaylistEntry({
    required this.rowId,
    required this.info,
    required this.addedAt,
  });
}

/// Same for recent-played.
class RecentEntry {
  final int rowId;
  final MusicInfo info;
  final DateTime lastPlayedAt;
  const RecentEntry({
    required this.rowId,
    required this.info,
    required this.lastPlayedAt,
  });
}

/// Snapshot of a download row with the song hydrated. UI layer maps these
/// into status icons (untouched / downloading / done / failed).
class DownloadEntry {
  final int rowId;
  final MusicInfo info;
  final DownloadStatus status;
  final Quality quality;
  final int bytes;
  final int totalBytes;
  final String? localPath;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;

  const DownloadEntry({
    required this.rowId,
    required this.info,
    required this.status,
    required this.quality,
    required this.bytes,
    required this.totalBytes,
    required this.localPath,
    required this.errorMessage,
    required this.createdAt,
    required this.completedAt,
  });

  double? get progress =>
      totalBytes <= 0 ? null : (bytes / totalBytes).clamp(0.0, 1.0);
}

enum DownloadStatus { queued, downloading, done, failed }

extension DownloadStatusX on DownloadStatus {
  String get code => switch (this) {
    DownloadStatus.queued => 'queued',
    DownloadStatus.downloading => 'downloading',
    DownloadStatus.done => 'done',
    DownloadStatus.failed => 'failed',
  };

  static DownloadStatus fromCode(String code) => switch (code) {
    'queued' => DownloadStatus.queued,
    'downloading' => DownloadStatus.downloading,
    'done' => DownloadStatus.done,
    'failed' => DownloadStatus.failed,
    _ => DownloadStatus.failed,
  };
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
      SearchHistoryCompanion.insert(keyword: trimmed, lastUsedAt: ts),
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
    final rows =
        await (select(searchHistory)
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
    final boundary =
        await (select(searchHistory)
              ..orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)])
              ..limit(1, offset: maxEntries))
            .getSingleOrNull();
    if (boundary == null) return;
    await (delete(searchHistory)..where(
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
    final id = await into(
      playlist,
    ).insert(PlaylistCompanion.insert(name: name.trim(), createdAt: created));
    return PlaylistData(id: id, name: name.trim(), createdAt: created);
  }

  Future<int> rename(int id, String newName) =>
      (update(playlist)..where((t) => t.id.equals(id))).write(
        PlaylistCompanion(name: Value(newName.trim())),
      );

  Future<int> delete_(int id) =>
      (delete(playlist)..where((t) => t.id.equals(id))).go();

  Stream<List<PlaylistData>> watchAll() => (select(
    playlist,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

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
    return (delete(playlistSong)..where(
          (t) => t.playlistId.equals(playlistId) & t.songKey.equals(songKey),
        ))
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
    final rows =
        await (select(playlistSong)
              ..where((t) => t.playlistId.equals(playlistId))
              ..orderBy([(t) => OrderingTerm.desc(t.addedAt)]))
            .get();
    return _decodeSongRows(rows);
  }

  /// Which playlists already contain [songKey]? Used by the "add to playlist"
  /// bottom sheet to show a checkbox state.
  Future<Set<int>> playlistsContaining(String songKey) async {
    final rows = await (select(
      playlistSong,
    )..where((t) => t.songKey.equals(songKey))).get();
    return rows.map((r) => r.playlistId).toSet();
  }

  List<PlaylistEntry> _decodeSongRows(List<PlaylistSongData> rows) {
    final out = <PlaylistEntry>[];
    for (final r in rows) {
      try {
        out.add(
          PlaylistEntry(
            rowId: r.id,
            info: musicInfoFromJson(
              jsonDecode(r.songJson) as Map<String, dynamic>,
            ),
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
    final rows =
        await (select(recentPlayed)
              ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
              ..limit(limit))
            .get();
    return _decode(rows);
  }

  Future<int> remove(String songKey) =>
      (delete(recentPlayed)..where((t) => t.songKey.equals(songKey))).go();

  Future<int> clear() => delete(recentPlayed).go();

  Future<void> _trimToCap() async {
    final boundary =
        await (select(recentPlayed)
              ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
              ..limit(1, offset: maxEntries))
            .getSingleOrNull();
    if (boundary == null) return;
    await (delete(recentPlayed)..where(
          (t) => t.lastPlayedAt.isSmallerOrEqualValue(boundary.lastPlayedAt),
        ))
        .go();
  }

  List<RecentEntry> _decode(List<RecentPlayedData> rows) {
    final out = <RecentEntry>[];
    for (final r in rows) {
      try {
        out.add(
          RecentEntry(
            rowId: r.id,
            info: musicInfoFromJson(
              jsonDecode(r.songJson) as Map<String, dynamic>,
            ),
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

/// Single source of truth for download state. The runtime scheduler (see
/// features/download/) calls these to enqueue / update progress / mark done.
@DriftAccessor(tables: [Download])
class DownloadDao extends DatabaseAccessor<AppDatabase>
    with _$DownloadDaoMixin {
  DownloadDao(super.db);

  Future<int> enqueue(MusicInfo info, Quality quality, {DateTime? now}) async {
    final ts = now ?? DateTime.now();
    // Re-enqueueing an existing (done / failed / downloading) row resets it.
    return into(download).insert(
      DownloadCompanion.insert(
        songKey: info.id,
        songJson: jsonEncode(musicInfoToJson(info)),
        status: DownloadStatus.queued.code,
        qualityCode: quality.code,
        createdAt: ts,
      ),
      onConflict: DoUpdate(
        (_) => DownloadCompanion(
          status: Value(DownloadStatus.queued.code),
          qualityCode: Value(quality.code),
          errorMessage: const Value(null),
          bytes: const Value(0),
          totalBytes: const Value(0),
          localPath: const Value(null),
          completedAt: const Value(null),
          createdAt: Value(ts),
        ),
        target: [download.songKey],
      ),
    );
  }

  Future<void> updateProgress(String songKey, int bytes, int totalBytes) =>
      (update(download)..where((t) => t.songKey.equals(songKey))).write(
        DownloadCompanion(
          status: Value(DownloadStatus.downloading.code),
          bytes: Value(bytes),
          totalBytes: Value(totalBytes),
        ),
      );

  Future<void> markDone(
    String songKey,
    String localPath,
    int totalBytes, {
    DateTime? now,
  }) => (update(download)..where((t) => t.songKey.equals(songKey))).write(
    DownloadCompanion(
      status: Value(DownloadStatus.done.code),
      localPath: Value(localPath),
      bytes: Value(totalBytes),
      totalBytes: Value(totalBytes),
      completedAt: Value(now ?? DateTime.now()),
      errorMessage: const Value(null),
    ),
  );

  Future<void> markFailed(String songKey, String reason) =>
      (update(download)..where((t) => t.songKey.equals(songKey))).write(
        DownloadCompanion(
          status: Value(DownloadStatus.failed.code),
          errorMessage: Value(reason),
        ),
      );

  Future<void> remove(String songKey) async {
    await (delete(download)..where((t) => t.songKey.equals(songKey))).go();
  }

  Future<DownloadEntry?> findBySongKey(String songKey) async {
    final row = await (select(
      download,
    )..where((t) => t.songKey.equals(songKey))).getSingleOrNull();
    return row == null ? null : _decodeRow(row);
  }

  Stream<DownloadEntry?> watchBySongKey(String songKey) {
    return (select(download)..where((t) => t.songKey.equals(songKey)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _decodeRow(row));
  }

  Stream<List<DownloadEntry>> watchAll() {
    return (select(download)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch()
        .map((rows) => [for (final r in rows) _decodeRow(r)]);
  }

  /// Sum of the totalBytes of done / downloading rows. Used by the settings
  /// page to display 缓存大小.
  Future<int> totalBytesCached() async {
    final rows = await (select(
      download,
    )..where((t) => t.status.equals(DownloadStatus.done.code))).get();
    return rows.fold<int>(0, (sum, r) => sum + (r.totalBytes));
  }

  Future<List<DownloadEntry>> listDone() async {
    final rows =
        await (select(download)
              ..where((t) => t.status.equals(DownloadStatus.done.code))
              ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
            .get();
    return [for (final r in rows) _decodeRow(r)];
  }

  Stream<List<DownloadEntry>> watchDone() {
    return (select(download)
          ..where((t) => t.status.equals(DownloadStatus.done.code))
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
        .watch()
        .map((rows) => [for (final r in rows) _decodeRow(r)]);
  }

  DownloadEntry _decodeRow(DownloadData r) {
    final info = musicInfoFromJson(
      jsonDecode(r.songJson) as Map<String, dynamic>,
    );
    return DownloadEntry(
      rowId: r.id,
      info: info,
      status: DownloadStatusX.fromCode(r.status),
      quality: QualityX.fromCode(r.qualityCode) ?? Quality.q320k,
      bytes: r.bytes,
      totalBytes: r.totalBytes,
      localPath: r.localPath,
      errorMessage: r.errorMessage,
      createdAt: r.createdAt,
      completedAt: r.completedAt,
    );
  }
}

/// A saved audiobook with its resume state hydrated.
class AudioBookmarkEntry {
  final int rowId;
  final AudioBook book;
  final int totalEpisodes;
  final int lastEpisodeIndex;
  final String? lastEpisodeCid;
  final String? lastEpisodeTitle;
  final int lastPositionMs;
  final DateTime savedAt;
  final DateTime? lastPlayedAt;

  const AudioBookmarkEntry({
    required this.rowId,
    required this.book,
    required this.totalEpisodes,
    required this.lastEpisodeIndex,
    required this.lastEpisodeCid,
    required this.lastEpisodeTitle,
    required this.lastPositionMs,
    required this.savedAt,
    required this.lastPlayedAt,
  });

  Duration get lastPosition => Duration(milliseconds: lastPositionMs);
  bool get started => lastPlayedAt != null;
}

/// 有声收藏 + 续播进度. Stores book metadata + resume only — the episode list
/// is fetched lazily on open (see Ting39Source.episodePage). Resume fields are
/// updated by the audiobook player as playback advances.
@DriftAccessor(tables: [AudioBookmark])
class AudioBookmarkDao extends DatabaseAccessor<AppDatabase>
    with _$AudioBookmarkDaoMixin {
  AudioBookmarkDao(super.db);

  /// Add or refresh a saved book. On re-save the metadata is updated but the
  /// resume progress is left intact.
  Future<void> save(AudioBook book, {DateTime? now}) async {
    final ts = now ?? DateTime.now();
    final bookJson = jsonEncode(book.toJson());
    await into(audioBookmark).insert(
      AudioBookmarkCompanion.insert(
        bookId: book.key,
        bookJson: bookJson,
        totalEpisodes: Value(book.totalEpisodes ?? 0),
        savedAt: ts,
      ),
      onConflict: DoUpdate(
        (_) => AudioBookmarkCompanion(
          bookJson: Value(bookJson),
          totalEpisodes: Value(book.totalEpisodes ?? 0),
        ),
        target: [audioBookmark.bookId],
      ),
    );
  }

  Future<void> remove(String bookId) =>
      (delete(audioBookmark)..where((t) => t.bookId.equals(bookId))).go();

  /// Persist resume position. Called as playback advances / on pause / on
  /// episode change. No-op (silently) if the book isn't saved.
  Future<void> updateProgress(
    String bookId, {
    required int episodeIndex,
    required String episodeCid,
    required String episodeTitle,
    required int positionMs,
    DateTime? now,
  }) {
    return (update(audioBookmark)..where((t) => t.bookId.equals(bookId))).write(
      AudioBookmarkCompanion(
        lastEpisodeIndex: Value(episodeIndex),
        lastEpisodeCid: Value(episodeCid),
        lastEpisodeTitle: Value(episodeTitle),
        lastPositionMs: Value(positionMs),
        lastPlayedAt: Value(now ?? DateTime.now()),
      ),
    );
  }

  Future<AudioBookmarkEntry?> findByBookId(String bookId) async {
    final row = await (select(
      audioBookmark,
    )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();
    return row == null ? null : _decode(row);
  }

  Stream<bool> watchIsSaved(String bookId) {
    return (select(audioBookmark)..where((t) => t.bookId.equals(bookId)))
        .watch()
        .map((rows) => rows.isNotEmpty);
  }

  /// All saved books, most-recently-played (or saved) first.
  Stream<List<AudioBookmarkEntry>> watchAll() {
    return (select(audioBookmark)..orderBy([
          (t) => OrderingTerm.desc(t.lastPlayedAt),
          (t) => OrderingTerm.desc(t.savedAt),
        ]))
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              if (_tryDecode(r) case final e?) e,
          ],
        );
  }

  AudioBookmarkEntry? _tryDecode(AudioBookmarkData r) {
    try {
      return _decode(r);
    } catch (_) {
      return null; // skip corrupted rows rather than breaking the whole list
    }
  }

  AudioBookmarkEntry _decode(AudioBookmarkData r) {
    return AudioBookmarkEntry(
      rowId: r.id,
      book: AudioBook.fromJson(jsonDecode(r.bookJson) as Map<String, dynamic>),
      totalEpisodes: r.totalEpisodes,
      lastEpisodeIndex: r.lastEpisodeIndex,
      lastEpisodeCid: r.lastEpisodeCid,
      lastEpisodeTitle: r.lastEpisodeTitle,
      lastPositionMs: r.lastPositionMs,
      savedAt: r.savedAt,
      lastPlayedAt: r.lastPlayedAt,
    );
  }
}

class AudioResumeEntry {
  final AudioBook book;
  final int totalEpisodes;
  final AudioEpisode episode;
  final Duration position;
  final DateTime updatedAt;

  const AudioResumeEntry({
    required this.book,
    required this.totalEpisodes,
    required this.episode,
    required this.position,
    required this.updatedAt,
  });
}

@DriftAccessor(tables: [AudioResume])
class AudioResumeDao extends DatabaseAccessor<AppDatabase>
    with _$AudioResumeDaoMixin {
  AudioResumeDao(super.db);

  Future<void> save({
    required AudioBook book,
    required int totalEpisodes,
    required AudioEpisode episode,
    required Duration position,
    DateTime? now,
  }) {
    return into(audioResume).insertOnConflictUpdate(
      AudioResumeCompanion.insert(
        id: const Value(1),
        bookJson: jsonEncode(book.toJson()),
        totalEpisodes: Value(totalEpisodes),
        episodeIndex: episode.index,
        episodeCid: episode.cid,
        episodeTitle: episode.title,
        positionMs: Value(position.inMilliseconds),
        updatedAt: now ?? DateTime.now(),
      ),
    );
  }

  Future<AudioResumeEntry?> latest() async {
    final row = await (select(
      audioResume,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    return row == null ? null : _decode(row);
  }

  Stream<AudioResumeEntry?> watchLatest() {
    return (select(audioResume)..where((t) => t.id.equals(1)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _decode(row));
  }

  AudioResumeEntry _decode(AudioResumeData row) => AudioResumeEntry(
    book: AudioBook.fromJson(jsonDecode(row.bookJson) as Map<String, dynamic>),
    totalEpisodes: row.totalEpisodes,
    episode: AudioEpisode(
      cid: row.episodeCid,
      title: row.episodeTitle,
      index: row.episodeIndex,
    ),
    position: Duration(milliseconds: row.positionMs),
    updatedAt: row.updatedAt,
  );
}

enum AudioCacheStatus { queued, downloading, done, failed }

extension AudioCacheStatusX on AudioCacheStatus {
  String get code => name;

  static AudioCacheStatus fromCode(String value) =>
      AudioCacheStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => AudioCacheStatus.failed,
      );
}

class AudioEpisodeCacheEntry {
  final String cacheKey;
  final AudioBook book;
  final AudioEpisode episode;
  final AudioCacheStatus status;
  final int bytes;
  final int totalBytes;
  final String? localPath;
  final String? errorMessage;
  final DateTime updatedAt;
  final DateTime lastAccessedAt;

  const AudioEpisodeCacheEntry({
    required this.cacheKey,
    required this.book,
    required this.episode,
    required this.status,
    required this.bytes,
    required this.totalBytes,
    required this.localPath,
    required this.errorMessage,
    required this.updatedAt,
    required this.lastAccessedAt,
  });
}

@DriftAccessor(tables: [AudioEpisodeCache])
class AudioEpisodeCacheDao extends DatabaseAccessor<AppDatabase>
    with _$AudioEpisodeCacheDaoMixin {
  AudioEpisodeCacheDao(super.db);

  static String key(String bookKey, String cid) => '$bookKey#$cid';

  Future<AudioEpisodeCacheEntry?> find(String bookKey, String cid) async {
    final row = await (select(
      audioEpisodeCache,
    )..where((t) => t.cacheKey.equals(key(bookKey, cid)))).getSingleOrNull();
    return row == null ? null : _decode(row);
  }

  Future<AudioEpisodeCacheEntry?> findByIndex(String bookKey, int index) async {
    final row =
        await (select(audioEpisodeCache)
              ..where(
                (t) => t.bookKey.equals(bookKey) & t.episodeIndex.equals(index),
              )
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _decode(row);
  }

  Future<void> enqueue(AudioBook book, AudioEpisode episode) async {
    final now = DateTime.now();
    await into(audioEpisodeCache).insert(
      AudioEpisodeCacheCompanion.insert(
        cacheKey: key(book.key, episode.cid),
        bookKey: book.key,
        bookJson: jsonEncode(book.toJson()),
        episodeIndex: episode.index,
        episodeCid: episode.cid,
        episodeTitle: episode.title,
        status: AudioCacheStatus.queued.code,
        updatedAt: now,
        lastAccessedAt: now,
      ),
      onConflict: DoUpdate(
        (_) => AudioEpisodeCacheCompanion(
          bookJson: Value(jsonEncode(book.toJson())),
          episodeIndex: Value(episode.index),
          episodeTitle: Value(episode.title),
          status: Value(AudioCacheStatus.queued.code),
          bytes: const Value(0),
          totalBytes: const Value(0),
          localPath: const Value(null),
          errorMessage: const Value(null),
          updatedAt: Value(now),
          lastAccessedAt: Value(now),
        ),
        target: [audioEpisodeCache.cacheKey],
      ),
    );
  }

  Future<void> updateProgress(String cacheKey, int bytes, int totalBytes) {
    return (update(
      audioEpisodeCache,
    )..where((t) => t.cacheKey.equals(cacheKey))).write(
      AudioEpisodeCacheCompanion(
        status: Value(AudioCacheStatus.downloading.code),
        bytes: Value(bytes),
        totalBytes: Value(totalBytes),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markDone(String cacheKey, String path, int bytes) {
    final now = DateTime.now();
    return (update(
      audioEpisodeCache,
    )..where((t) => t.cacheKey.equals(cacheKey))).write(
      AudioEpisodeCacheCompanion(
        status: Value(AudioCacheStatus.done.code),
        bytes: Value(bytes),
        totalBytes: Value(bytes),
        localPath: Value(path),
        errorMessage: const Value(null),
        updatedAt: Value(now),
        lastAccessedAt: Value(now),
      ),
    );
  }

  Future<void> markFailed(String cacheKey, String message) {
    return (update(
      audioEpisodeCache,
    )..where((t) => t.cacheKey.equals(cacheKey))).write(
      AudioEpisodeCacheCompanion(
        status: Value(AudioCacheStatus.failed.code),
        errorMessage: Value(message),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> touch(String cacheKey) {
    return (update(
      audioEpisodeCache,
    )..where((t) => t.cacheKey.equals(cacheKey))).write(
      AudioEpisodeCacheCompanion(lastAccessedAt: Value(DateTime.now())),
    );
  }

  /// Rows left queued/downloading by a previous run (app killed mid-download)
  /// have nothing working on them anymore; mark them failed so the UI offers a
  /// retry instead of an endless spinner.
  Future<void> failInterrupted() {
    return (update(audioEpisodeCache)..where(
          (t) => t.status.isIn([
            AudioCacheStatus.queued.code,
            AudioCacheStatus.downloading.code,
          ]),
        ))
        .write(
          AudioEpisodeCacheCompanion(
            status: Value(AudioCacheStatus.failed.code),
            errorMessage: const Value('下载被中断'),
          ),
        );
  }

  Stream<List<AudioEpisodeCacheEntry>> watchBook(String bookKey) {
    return (select(audioEpisodeCache)
          ..where((t) => t.bookKey.equals(bookKey))
          ..orderBy([(t) => OrderingTerm.asc(t.episodeIndex)]))
        .watch()
        .map((rows) => rows.map(_decode).toList(growable: false));
  }

  Future<List<AudioEpisodeCacheEntry>> listDone() async {
    final rows =
        await (select(audioEpisodeCache)
              ..where((t) => t.status.equals(AudioCacheStatus.done.code))
              ..orderBy([(t) => OrderingTerm.asc(t.lastAccessedAt)]))
            .get();
    return rows.map(_decode).toList(growable: false);
  }

  Future<int> totalBytesCached() async {
    final sum = audioEpisodeCache.bytes.sum();
    final query = selectOnly(audioEpisodeCache)
      ..addColumns([sum])
      ..where(audioEpisodeCache.status.equals(AudioCacheStatus.done.code));
    return (await query.getSingle()).read(sum) ?? 0;
  }

  Future<void> remove(String cacheKey) => (delete(
    audioEpisodeCache,
  )..where((t) => t.cacheKey.equals(cacheKey))).go();

  Future<void> clearRows() => delete(audioEpisodeCache).go();

  AudioEpisodeCacheEntry _decode(AudioEpisodeCacheData row) =>
      AudioEpisodeCacheEntry(
        cacheKey: row.cacheKey,
        book: AudioBook.fromJson(
          jsonDecode(row.bookJson) as Map<String, dynamic>,
        ),
        episode: AudioEpisode(
          cid: row.episodeCid,
          title: row.episodeTitle,
          index: row.episodeIndex,
        ),
        status: AudioCacheStatusX.fromCode(row.status),
        bytes: row.bytes,
        totalBytes: row.totalBytes,
        localPath: row.localPath,
        errorMessage: row.errorMessage,
        updatedAt: row.updatedAt,
        lastAccessedAt: row.lastAccessedAt,
      );
}
