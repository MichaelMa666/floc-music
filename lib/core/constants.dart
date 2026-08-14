/// Default values for the music URL proxy.
///
/// Overridable at runtime via the settings page. See `docs/contract.md` §7.2.
const String kDefaultMusicUrlApiBase = 'https://lxmusicapi.onrender.com';
const String kDefaultMusicUrlApiKey = 'share-v3';

/// Playback resolver used after the Huibq proxy stopped resolving. This is the
/// Kuwo path used by the QDY aggregate LX source; it searches by song title +
/// artist and returns a short-lived stream URL.
const String kKuwoResolverApi = 'https://oiapi.net/api/Kuwo';

/// User-Agent string sent by the app's own HTTP requests.
/// Individual sources may override this with their own source-specific UA.
const String kAppUserAgent = 'floc_music/1.0';
