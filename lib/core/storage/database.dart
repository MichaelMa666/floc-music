import 'package:drift/drift.dart';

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

@DriftDatabase(tables: [SearchHistory], daos: [SearchHistoryDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;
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
