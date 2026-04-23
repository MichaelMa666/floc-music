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

  AppDependencies({
    required this.dio,
    required this.sdk,
    required this.audioHandler,
    required this.db,
    required this.prefs,
    required this.modePrefs,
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
    final urlProvider = LxmusicApiProvider(dio: dio);
    final sdk = MusicSdk(sources: sources, urlProvider: urlProvider);

    final prefs = await SharedPreferences.getInstance();
    final modePrefs = PlaybackModePreferences(prefs);

    final db = await _openDatabase();
    final resolver = PlayUrlResolver(sdk: sdk, urlProvider: urlProvider);

    final audioHandler = await AudioService.init<FlocAudioHandler>(
      builder: () => FlocAudioHandler(
        resolver: resolver,
        modePreferences: modePrefs,
        recentPlayedDao: db.recentPlayedDao,
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.floc.music.channel',
        androidNotificationChannelName: 'Floc Music',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );

    return AppDependencies(
      dio: dio,
      sdk: sdk,
      audioHandler: audioHandler,
      db: db,
      prefs: prefs,
      modePrefs: modePrefs,
    );
  }

  /// Override list for `ProviderScope(overrides: deps.overrides)`.
  List<Override> get overrides => [
    audioHandlerProvider.overrideWithValue(audioHandler),
    musicSdkProvider.overrideWithValue(sdk),
    searchHistoryDaoProvider.overrideWithValue(db.searchHistoryDao),
    playlistDaoProvider.overrideWithValue(db.playlistDao),
    recentPlayedDaoProvider.overrideWithValue(db.recentPlayedDao),
    modePreferencesProvider.overrideWithValue(modePrefs),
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
  (ref) => throw UnimplementedError('searchHistoryDaoProvider must be overridden'),
);

final modePreferencesProvider = Provider<PlaybackModePreferences>(
  (ref) => throw UnimplementedError('modePreferencesProvider must be overridden'),
);

final playlistDaoProvider = Provider<PlaylistDao>(
  (ref) => throw UnimplementedError('playlistDaoProvider must be overridden'),
);

final recentPlayedDaoProvider = Provider<RecentPlayedDao>(
  (ref) => throw UnimplementedError('recentPlayedDaoProvider must be overridden'),
);
