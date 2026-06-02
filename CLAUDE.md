# CLAUDE.md

Guidance for AI assistants (and humans) working in this repo. Read this first to get oriented quickly.

## What this is

**floc_music** — a personal, multi-source music player for Android & iOS, built in Flutter with an Apple-Music / iOS visual style. It aggregates search across **5 Chinese music services** and plays/downloads tracks, with cross-source fallback when a song is blocked on its origin service.

- Sources: **Kuwo (`kw`), KuGou (`kg`), QQ Music (`tx`), NetEase (`wy`), Migu (`mg`)**.
- Playable stream URLs are resolved through an external **lxmusicapi** proxy (default `https://lxmusicapi.onrender.com`, overridable in Settings). The per-source code under `music_sdk/sources/` handles **search, tip-search (suggestions), lyrics, and cover art** — *not* stream URLs.
- Single flavor, light theme only, no auth/accounts. Strictly personal use.

## Tech stack

| Concern | Choice |
|---|---|
| Language | Dart `^3.8.1`, Flutter (stable) |
| State / DI | `flutter_riverpod` ^2.5 |
| Audio engine | `just_audio` ^0.9 |
| Background / lock-screen / media buttons | `audio_service` ^0.18 |
| HTTP | `dio` ^5.7 |
| Local DB | `drift` ^2.20 + `sqlite3_flutter_libs` (codegen) |
| KV settings | `shared_preferences` ^2.3 |
| Paths | `path_provider` ^2.1 |
| Crypto (source signing) | `crypto`, `encrypt`, `pointycastle` (RSA/DES), `archive` (zlib for KuGou KRC lyrics) |

> `go_router` is declared in pubspec but **not actually used** — navigation is plain `Navigator` (see Routing). Don't assume it's wired up.

## Project layout

```
lib/
├── main.dart                 # entry: build deps, ProviderScope, error-boundary app
├── app.dart                  # MaterialApp, theme, system UI chrome
├── core/                     # shared infra (HTTP, storage, theme, toast, ui helpers)
│   ├── constants.dart        # default proxy base URL / key / app UA
│   ├── http/dio_provider.dart
│   ├── storage/database.dart # Drift schema + DAOs (+ database.g.dart generated)
│   ├── theme/tokens.dart     # iOS-style color/design tokens + per-source pill styles
│   ├── lrc/lrc_parser.dart   # LRC → timed lines
│   └── ui/, toast/, async/
├── music_sdk/                # ★ PURE DART, no Flutter imports — keep it that way
│   ├── types.dart            # MusicInfo, sealed *Meta, Quality, SearchResult, exceptions
│   ├── music_sdk.dart        # searchAll / searchOthers / findMusic
│   ├── api_source.dart       # LxmusicApiProvider (stream-URL proxy client)
│   ├── matching/             # levenshtein + normalize + find_music ranking
│   ├── internal/             # serialization (MusicInfo ↔ JSON), format
│   └── sources/{kw,kg,tx,wy,mg}/  # per-source search / tip / lyric / pic / crypto
└── features/                 # UI + feature logic (Riverpod)
    ├── bootstrap/dependencies.dart  # AppDependencies.create() → ProviderScope overrides
    ├── player/               # audio_handler, providers, playback_queue, resolvers,
    │                         #   mini_player, player_page, lyric_view, mode_preferences
    ├── download/             # scheduler (FIFO, ≤2 concurrent), local-first resolver, cache
    ├── search/               # search_page + providers (the app's home screen)
    ├── library/              # playlists, playlist detail, recent, add-to-playlist sheet
    ├── settings/             # proxy URL, default quality, cache mgmt
    ├── shared/               # song_row, song_pic_provider
    └── shell/home_shell.dart # root scaffold = search-as-home + docked mini-player
```

**Architecture:** feature-based UI on top of a **pure-Dart `music_sdk/` library**. Keep `music_sdk/` free of Flutter/Riverpod/dio-Flutter deps so it stays unit-testable in isolation.

Design docs live in `docs/` — `contract.md` (behavior/API contract), `plan.md`, `ui-spec.md`. Consult `contract.md` when changing SDK or proxy behavior.

## State management (Riverpod)

Singletons are built once in `features/bootstrap/dependencies.dart` and injected via `ProviderScope(overrides: deps.overrides)` in `main.dart`. Key providers:

- **Singletons (`Provider`):** `audioHandlerProvider`, `musicSdkProvider`, `downloadDaoProvider`, `playlistDaoProvider`, `downloadSchedulerProvider`, `modePreferencesProvider`.
- **Reactive (`StreamProvider`):** `playbackQueueProvider`, `playbackStateProvider`, `playbackPositionProvider`, `isPlayingProvider`, `recentPlayedStreamProvider`, `downloadedSongsStreamProvider`, `playlistsStreamProvider`.
- **Search:** `searchKeywordProvider` (`StateProvider`), `searchResultsProvider` (`FutureProvider.family<List<MusicInfo>, String>`, interleaves all sources round-robin), `tipSearchControllerProvider` (debounced suggestions).

When adding UI that reacts to playback or library data, **watch the stream providers** rather than calling the handler/DAO directly.

## Audio & playback

Core: `features/player/audio_handler.dart` → `FlocAudioHandler extends BaseAudioHandler with SeekHandler`, wrapping a `just_audio` `AudioPlayer` and wired through `AudioService.init` for background/lock-screen control.

- **Queue:** `PlaybackQueue` (immutable snapshot — items, `currentIndex`, mode, origin). Search-originated queues are single-song + `singleLoop`.
- **Modes:** `PlaybackMode { sequential, random, singleLoop }`, persisted via `mode_preferences.dart` (shared_preferences).
- **URL resolution chain** (this is the important part):
  1. `LocalFirstResolver` — if the song is in the `downloads` table as `done`, play the local `file://`.
  2. `ProxyPlayUrlResolver` — hit lxmusicapi `GET {base}/url/{source}/{songId}/{quality}` with header `X-Request-Key`. Response code `0`=ok, `1`=IP blocked, `2`=not found, `5`=rate limited.
  3. On failure → `findMusic()` (`music_sdk/matching/`) searches the *other* sources and ranks candidates (Levenshtein on normalized CN text, 8-tier ranking, ±5s duration tolerance), then retries resolution against each until one plays. **This cross-source fallback is the app's key feature.**

Mini-player (64pt, docked) and full `player_page` (gradient bg, cover↔lyric toggle, mode cycle, source pill) both read playback stream providers.

## Networking

Single shared `dio` instance (`core/http/dio_provider.dart`) — 10s connect / 15s receive timeout, UA `floc_music/1.0`, plus an interceptor that **force-parses JSON** even when a source returns `text/plain`/`text/html` content-types. Per-source signing (RSA weapi, DES, zzcSign, MD5) lives in each `sources/*/crypto.dart`.

## Data models

`music_sdk/types.dart`:
- `MusicInfo { id ("{source}_{songId}"), name, singer, source, interval?, meta }`.
- `meta` is a **sealed** hierarchy: `MusicInfoMetaOnline` (kw/wy), `...Kg` (hash-based), `...Tx` (mid-based), `...Mg` (copyright-based). Pattern-match on it.
- `Quality { q128k, q320k, flac, flac24bit }`, `SearchResult`, `LyricInfo { lyric, tlyric?, rlyric?, lxlyric? }`, `MusicUrlInfo`.
- Sealed exception families: `SearchException` / `MusicUrlException` (network / empty / blocked / rate-limited / not-found / unsupported-quality). Handle these by type, don't swallow.

`MusicInfo` ↔ JSON via `music_sdk/internal/serialization.dart`; stored songs survive source-meta changes.

## Local storage (Drift / SQLite)

`core/storage/database.dart`, file `~/{app-support}/floc_music.sqlite`, **schemaVersion 3**, foreign keys ON. Tables/DAOs:

- `search_history` (unique keyword, ~15 cap) — `SearchHistoryDao`
- `playlist` + `playlist_song` (stores full `MusicInfo` as `songJson`) — `PlaylistDao`
- `recent_played` (unique songKey, 100 cap, UI shows top 10) — `RecentPlayedDao`
- `downloads` (songKey, `songJson`, `status` queued/downloading/done/failed, `bytes`/`totalBytes`, `localPath`) — `DownloadDao`

**Any schema change requires regenerating `database.g.dart`** (see Commands).

## Routing

No router package in use. Root is `features/shell/home_shell.dart`: **search page is the home screen** (idle state shows recent + playlists inline), with a docked mini-player. `Navigator.push` opens `SettingsPage`, `PlayerPage`, `PlaylistDetailPage`. Long-press a song → iOS-style action sheet (`core/ui/ios_action_sheet.dart`).

## Platform specifics

- **Android** (`android/app/src/main/`): `MainActivity` extends `AudioServiceActivity`; manifest declares `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK` + `WAKE_LOCK`, the audio_service `MediaBrowserService` and `MediaButtonReceiver`. A `floc_music/app` MethodChannel exposes `moveToBackground` so system-back at root backgrounds the app (keeps playing) instead of finishing.
- **iOS** (`ios/Runner/Info.plist`): `UIBackgroundModes=[audio]`; `NSAllowsArbitraryLoads=true` because some sources hand back `http://` stream URLs. Watch file extensions on downloads — wrong extension makes AVPlayer throw `-11829`.

## Theming

`core/theme/tokens.dart` — Material 3 light, `NoSplash`, accent **`#FF2D55`** (Apple Music red). Source pills are color-coded: kw blue, kg green, tx orange, mg purple, wy red. Full player uses a pink→cream vertical gradient.

## Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after ANY Drift schema change
flutter run                                                 # device/emulator
flutter analyze                                             # keep clean
flutter test                                                # unit tests live in test/ (31 files)
dart run flutter_launcher_icons                             # after changing assets/icon
```

## Conventions & gotchas

- Keep `music_sdk/` **pure Dart** — no Flutter imports. It's the testable core.
- Match a song by its stable `id` (`{source}_{songId}`) / `songKey`, not by title.
- Boot is guarded: failures in `AppDependencies.create()` render `_BootErrorApp` ("启动失败") so on-device errors are visible without a debugger.
- Stream URLs come **only** from the lxmusicapi proxy; source modules never produce them. When proxy resolution fails, the fix is usually in the `findMusic` fallback path, not the source.
- UI copy is Chinese; code/identifiers are English.
- This is a personal-use, single-region music aggregator — treat source-signing crypto as faithful ports of upstream (lx-music) logic; don't "clean it up" without checking `docs/contract.md`.
```
