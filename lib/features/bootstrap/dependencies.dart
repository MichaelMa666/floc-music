import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/http/dio_provider.dart';
import '../../core/storage/database.dart';
import '../../music_sdk/api_source.dart';
import '../../music_sdk/music_sdk.dart';
import '../../music_sdk/sources/kg/kg_source.dart';
import '../../music_sdk/sources/kw/kw_source.dart';
import '../../music_sdk/sources/mg/mg_source.dart';
import '../../music_sdk/sources/source.dart';
import '../../music_sdk/sources/tx/tx_source.dart';
import '../../music_sdk/sources/wy/wy_source.dart';
import '../../music_sdk/types.dart';
import '../audio/audio_book_player.dart';
import '../audio/audio_cache_manager.dart';
import '../audio/audio_providers.dart';
import '../audio/audiobook_source.dart';
import '../audio/bili/bili_client.dart';
import '../audio/bili/bili_source.dart';
import '../audio/bili/bili_stream_server.dart';
import '../audio/ting39/ting39_client.dart';
import '../audio/ting39/ting39_source.dart';
import '../audio/qtfm/qtfm_client.dart';
import '../audio/qtfm/qtfm_source.dart';
import '../audio/ting55/ting55_client.dart';
import '../audio/ting55/ting55_source.dart';
import '../download/cache_manager.dart';
import '../download/download_scheduler.dart';
import '../download/local_first_resolver.dart';
import '../player/audio_handler.dart';
import '../player/mode_preferences.dart';
import '../player/play_url_resolver.dart';
import '../player/providers.dart';

/// Container for the app's long-lived singletons. Built once at startup,
/// wired into ProviderScope via overrides.
class AppDependencies {
  final Dio dio;
  final MusicSdk sdk;
  final FlocAudioHandler audioHandler;
  final AppDatabase db;
  final SharedPreferences prefs;
  final PlaybackModePreferences modePrefs;
  final DownloadScheduler downloader;
  final CacheManager cache;
  final Ting39Source ting39Source;
  final Ting55Source ting55Source;
  final AudiobookSources audiobookSources;
  final AudioBookPlayer audioBookPlayer;
  final AudioCacheManager audioCache;

  AppDependencies({
    required this.dio,
    required this.sdk,
    required this.audioHandler,
    required this.db,
    required this.prefs,
    required this.modePrefs,
    required this.downloader,
    required this.cache,
    required this.ting39Source,
    required this.ting55Source,
    required this.audiobookSources,
    required this.audioBookPlayer,
    required this.audioCache,
  });

  static Future<AppDependencies> create() async {
    final dio = buildDio();

    final sources = <MusicSource, Source>{
      MusicSource.kg: KgSource(dio),
      MusicSource.kw: KwSource(dio),
      MusicSource.tx: TxSource(dio),
      MusicSource.wy: WySource(dio),
      MusicSource.mg: MgSource(dio),
    };

    final prefs = await SharedPreferences.getInstance();
    final modePrefs = PlaybackModePreferences(prefs);

    final urlProvider = KuwoSearchUrlProvider(dio: dio);
    final sdk = MusicSdk(sources: sources, urlProvider: urlProvider);

    final db = await _openDatabase();
    final downloadsDir = Directory(
      '${(await getApplicationSupportDirectory()).path}/downloads',
    );
    final proxyResolver = ProxyPlayUrlResolver(
      sdk: sdk,
      urlProvider: urlProvider,
    );
    final resolver = LocalFirstResolver(
      delegate: proxyResolver,
      dao: db.downloadDao,
    );
    final downloader = DownloadScheduler(
      dio: dio,
      dao: db.downloadDao,
      resolver: proxyResolver, // downloads should always hit the network
      downloadsDir: downloadsDir,
    );
    final cache = CacheManager(dao: db.downloadDao, downloadsDir: downloadsDir);

    final audioHandler = await AudioService.init<FlocAudioHandler>(
      builder: () => FlocAudioHandler(
        resolver: resolver,
        modePreferences: modePrefs,
        recentPlayedDao: db.recentPlayedDao,
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.floc.music.channel',
        androidNotificationChannelName: 'Floc Music',
        // Keep the foreground service alive while paused. Tearing it down on
        // pause would kill the audiobook player's background playback (it
        // rides this same media session), and on screen-off the OS would then
        // suspend / kill the process. (An *ongoing* notification would force
        // stop-on-pause, so the notification is left dismissible instead.)
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
      ),
    );

    // 有声: independent audiobook source + player, but it shares the one media
    // session with the music handler so it keeps the foreground service +
    // wakelock in the background. On activation it pauses the music player and
    // asks the handler to mirror it; the music handler symmetrically takes the
    // session back (and pauses the audiobook) when it starts playing.
    // Order here is the search interleave order (bili, ting55, then qtfm).
    // ting39 stays registered only so saved ting39 books keep playing; it opts out of
    // search (see Ting39Source.includeInSearch).
    final ting39Source = Ting39Source(Ting39Client(dio: dio));
    final biliSource = BiliSource(
      BiliClient(dio: dio),
      BiliStreamServer(dio: dio),
    );
    final ting55Source = Ting55Source(Ting55Client(dio: dio));
    final qtfmSource = QtfmSource(QtfmClient(dio: dio));
    final audiobookSources = AudiobookSources([
      ting39Source,
      biliSource,
      ting55Source,
      qtfmSource,
    ]);
    final audioCacheDir = Directory(
      '${(await getApplicationSupportDirectory()).path}/audio_cache',
    );
    await db.audioEpisodeCacheDao.failInterrupted();
    final audioCache = AudioCacheManager(
      dio: dio,
      sources: audiobookSources,
      dao: db.audioEpisodeCacheDao,
      cacheDir: audioCacheDir,
    );
    final audioBookPlayer = AudioBookPlayer(
      sources: audiobookSources,
      bookmarkDao: db.audioBookmarkDao,
      resumeDao: db.audioResumeDao,
      cache: audioCache,
      prefs: prefs,
      onActivate: () async {
        await audioHandler.pause();
        audioHandler.activateExternal();
      },
      onDeactivate: () => audioHandler.deactivateExternal(),
    );
    await audioBookPlayer.restoreLastSession();
    audioHandler.attachExternalSource(audioBookPlayer);
    audioHandler.onWillPlay = () {
      audioBookPlayer.pause();
      audioHandler.deactivateExternal();
    };

    return AppDependencies(
      dio: dio,
      sdk: sdk,
      audioHandler: audioHandler,
      db: db,
      prefs: prefs,
      modePrefs: modePrefs,
      downloader: downloader,
      cache: cache,
      ting39Source: ting39Source,
      ting55Source: ting55Source,
      audiobookSources: audiobookSources,
      audioBookPlayer: audioBookPlayer,
      audioCache: audioCache,
    );
  }

  /// Override list for `ProviderScope(overrides: deps.overrides)`.
  List<Override> get overrides => [
    audioHandlerProvider.overrideWithValue(audioHandler),
    musicSdkProvider.overrideWithValue(sdk),
    searchHistoryDaoProvider.overrideWithValue(db.searchHistoryDao),
    playlistDaoProvider.overrideWithValue(db.playlistDao),
    recentPlayedDaoProvider.overrideWithValue(db.recentPlayedDao),
    downloadDaoProvider.overrideWithValue(db.downloadDao),
    modePreferencesProvider.overrideWithValue(modePrefs),
    downloadSchedulerProvider.overrideWithValue(downloader),
    cacheManagerProvider.overrideWithValue(cache),
    ting39SourceProvider.overrideWithValue(ting39Source),
    ting55SourceProvider.overrideWithValue(ting55Source),
    audiobookSourcesProvider.overrideWithValue(audiobookSources),
    audioBookPlayerProvider.overrideWithValue(audioBookPlayer),
    audioBookmarkDaoProvider.overrideWithValue(db.audioBookmarkDao),
    audioResumeDaoProvider.overrideWithValue(db.audioResumeDao),
    audioEpisodeCacheDaoProvider.overrideWithValue(db.audioEpisodeCacheDao),
    audioCacheManagerProvider.overrideWithValue(audioCache),
    sharedPreferencesProvider.overrideWithValue(prefs),
  ];
}

Future<AppDatabase> _openDatabase() async {
  final dir = await getApplicationSupportDirectory();
  final file = '${dir.path}/floc_music.sqlite';
  final executor = LazyDatabase(() async => NativeDatabase(File(file)));
  return AppDatabase(executor);
}

/// Global Riverpod handles for the SDK + DAO + mode prefs. Overridden in
/// main() with the real singletons; read throughout the UI tree.
final musicSdkProvider = Provider<MusicSdk>(
  (ref) => throw UnimplementedError('musicSdkProvider must be overridden'),
);

final searchHistoryDaoProvider = Provider<SearchHistoryDao>(
  (ref) =>
      throw UnimplementedError('searchHistoryDaoProvider must be overridden'),
);

final modePreferencesProvider = Provider<PlaybackModePreferences>(
  (ref) =>
      throw UnimplementedError('modePreferencesProvider must be overridden'),
);

final playlistDaoProvider = Provider<PlaylistDao>(
  (ref) => throw UnimplementedError('playlistDaoProvider must be overridden'),
);

final recentPlayedDaoProvider = Provider<RecentPlayedDao>(
  (ref) =>
      throw UnimplementedError('recentPlayedDaoProvider must be overridden'),
);

final downloadDaoProvider = Provider<DownloadDao>(
  (ref) => throw UnimplementedError('downloadDaoProvider must be overridden'),
);

final downloadSchedulerProvider = Provider<DownloadScheduler>(
  (ref) =>
      throw UnimplementedError('downloadSchedulerProvider must be overridden'),
);

final cacheManagerProvider = Provider<CacheManager>(
  (ref) => throw UnimplementedError('cacheManagerProvider must be overridden'),
);

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);
