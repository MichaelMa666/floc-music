import '../types.dart';
import 'normalize.dart';

/// Cross-source fuzzy match. Given a [target] song and raw search results
/// from other sources, returns candidate [MusicInfo]s that are likely the
/// same song ranked from best to worst.
///
/// Mirrors lx-music `src/utils/musicSdk/index.js:73-167` (`findMusic`).
///
/// Two passes:
///   1. **Per-source triage** (3 rounds). For each other source, keep the
///      first candidate that clears the duration filter (±5 s) and matches
///      one of the three criteria tiers below. At most one winner per source.
///        Round 1: musicName exact + singer includes
///        Round 2: singer exact + musicName includes
///        Round 3: album equal (or target has empty album) + singer includes + musicName includes
///   2. **Global 9-tier sort**. Reorder winners from strictest to loosest:
///       1. singer==  && musicName== && interval==
///       2. musicName== && singer==  && album==
///       3. singer==  && musicName==
///       4. musicName== && interval==
///       5. singer==   && interval==
///       6. interval==
///       7. musicName==
///       8. singer==
///       9. album==
///      Anything left over keeps original order and is appended.
///
/// The algorithm is pure — no network, no IO. [MusicSdk] runs the searches;
/// this function just ranks.
List<MusicInfo> findMusicMatches(
  MusicInfo target,
  List<SearchResult> otherSources,
) {
  final fMusicName = filterStr(target.name);
  final fSinger = filterStr(sortSingers(target.singer));
  final fAlbumName = filterStr(target.meta.albumName);
  final fIntervalSec = target.interval?.inSeconds ?? 0;
  final targetInterval = target.interval;

  // lx's `isEqualsInterval`: abs((fInterval || intv) - (intv || fInterval)) < 5
  bool intervalClose(int intv) {
    final a = fIntervalSec == 0 ? intv : fIntervalSec;
    final b = intv == 0 ? fIntervalSec : intv;
    return (a - b).abs() < 5;
  }

  bool nameIncludes(String name) =>
      fMusicName.contains(name) || name.contains(fMusicName);

  bool singerIncludes(String singer) {
    if (fSinger.isEmpty) return true;
    return fSinger.contains(singer) || singer.contains(fSinger);
  }

  bool albumMatches(String album) {
    if (fAlbumName.isEmpty) return true;
    return fAlbumName == album;
  }

  // ---- Pass 1: at most one winner per source -------------------------------
  final winners = <_Candidate>[];
  for (final sr in otherSources) {
    final candidates = [
      for (final m in sr.list)
        _Candidate(
          info: m,
          fMusicName: filterStr(m.name),
          fSinger: filterStr(sortSingers(m.singer)),
          fAlbumName: filterStr(m.meta.albumName),
          fIntervalSec: m.interval?.inSeconds ?? 0,
        ),
    ];

    _Candidate? winner;
    // Round 1 — also where interval filtering happens; failing candidates are
    // marked `dropped` so rounds 2/3 skip them.
    for (final c in candidates) {
      if (!intervalClose(c.fIntervalSec)) {
        c.dropped = true;
        continue;
      }
      if (c.fMusicName == fMusicName && singerIncludes(c.fSinger)) {
        winner = c;
        break;
      }
    }
    if (winner == null) {
      for (final c in candidates) {
        if (c.dropped) continue;
        if (c.fSinger == fSinger && nameIncludes(c.fMusicName)) {
          winner = c;
          break;
        }
      }
    }
    if (winner == null) {
      for (final c in candidates) {
        if (c.dropped) continue;
        if (albumMatches(c.fAlbumName) &&
            singerIncludes(c.fSinger) &&
            nameIncludes(c.fMusicName)) {
          winner = c;
          break;
        }
      }
    }
    if (winner != null) winners.add(winner);
  }

  if (winners.isEmpty) return const [];

  // ---- Pass 2: 9-tier extraction over the winners --------------------------
  final pool = winners.toList();
  final ordered = <_Candidate>[];

  void extract(bool Function(_Candidate) match) {
    // Iterate in reverse so removeAt(i) is cheap and the winning order across
    // the original pool is preserved (we reverse the buffer at the end).
    final buf = <_Candidate>[];
    for (var i = pool.length - 1; i >= 0; i--) {
      if (match(pool[i])) {
        buf.add(pool.removeAt(i));
      }
    }
    ordered.addAll(buf.reversed);
  }

  extract((c) =>
      c.fSinger == fSinger &&
      c.fMusicName == fMusicName &&
      c.info.interval == targetInterval);
  extract((c) =>
      c.fMusicName == fMusicName &&
      c.fSinger == fSinger &&
      c.fAlbumName == fAlbumName);
  extract((c) => c.fSinger == fSinger && c.fMusicName == fMusicName);
  extract((c) => c.fMusicName == fMusicName && c.info.interval == targetInterval);
  extract((c) => c.fSinger == fSinger && c.info.interval == targetInterval);
  extract((c) => c.info.interval == targetInterval);
  extract((c) => c.fMusicName == fMusicName);
  extract((c) => c.fSinger == fSinger);
  extract((c) => c.fAlbumName == fAlbumName);

  ordered.addAll(pool); // leftovers keep original order

  return [for (final c in ordered) c.info];
}

class _Candidate {
  final MusicInfo info;
  final String fMusicName;
  final String fSinger;
  final String fAlbumName;
  final int fIntervalSec;
  bool dropped;

  _Candidate({
    required this.info,
    required this.fMusicName,
    required this.fSinger,
    required this.fAlbumName,
    required this.fIntervalSec,
  }) : dropped = false;
}
