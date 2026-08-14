import 'dart:convert';

import 'package:archive/archive.dart';

import '../../music_sdk/internal/serialization.dart';
import '../../music_sdk/types.dart';

/// floc_music single-song share — clipboard "口令" style.
///
/// A share is a short block of text the user copies into any chat. It carries
/// a friendly header (so the friend sees what the song is) plus a machine link
/// `flocmusic://song?v=1&d=<payload>`, where `<payload>` is
/// base64url( gzip( utf8( versioned MusicInfo JSON ) ) ) with `=` padding
/// stripped. The whole song travels inside the text — no server, no domain.
///
/// The receiver's app reads the clipboard on launch / resume, pulls the link
/// back out of whatever else got pasted around it ([extractSongLink]), decodes
/// it, and plays via the normal proxy + findMusic chain.
///
/// Kept pure Dart (no Flutter imports) so it stays unit-testable next to
/// music_sdk.
const String kShareScheme = 'flocmusic';
const String kShareSongHost = 'song';

/// Bumped if the link wire-format itself changes (not the inner MusicInfo
/// schema, which carries its own `v`). Lets a newer reader reject older links.
const int kShareLinkVersion = 1;

/// Matches a floc_music song link embedded anywhere inside free-form text.
/// base64url uses `A-Z a-z 0-9 - _`; padding `=` is stripped on encode but
/// tolerated here so a hand-pasted link still parses.
final RegExp _linkPattern = RegExp(
  r'flocmusic://song\?v=\d+&d=[A-Za-z0-9_=-]+',
);

/// Builds the bare machine link for [info].
String encodeSongLink(MusicInfo info) {
  final json = encodeMusicInfo(info);
  final gzipped = GZipEncoder().encode(utf8.encode(json)) ?? const <int>[];
  final payload = base64Url.encode(gzipped).replaceAll('=', '');
  return Uri(
    scheme: kShareScheme,
    host: kShareSongHost,
    queryParameters: {'v': '$kShareLinkVersion', 'd': payload},
  ).toString();
}

/// Builds the human-facing 口令 block that the user copies and sends.
///
/// The friend just pastes this whole thing back — the header is for them to
/// read, the trailing link is what the app picks up.
String encodeSongToken(MusicInfo info) {
  return '🎵 ${info.name} - ${info.singer}\n'
      '复制这条消息，打开 floc music 即可收听 👇\n'
      '${encodeSongLink(info)}';
}

/// Parses a single floc_music link string back into a [MusicInfo].
///
/// Returns null for anything that isn't a well-formed floc_music song link
/// (wrong scheme/host, unknown version, corrupt payload, unknown source, …)
/// so callers can show a friendly "无法识别的分享码" toast instead of crashing.
MusicInfo? decodeSongLink(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  if (uri.scheme != kShareScheme || uri.host != kShareSongHost) return null;

  final version = int.tryParse(uri.queryParameters['v'] ?? '');
  if (version == null || version > kShareLinkVersion) return null;

  final payload = uri.queryParameters['d'];
  if (payload == null || payload.isEmpty) return null;

  try {
    final gzipped = base64Url.decode(_padBase64(payload));
    final json = utf8.decode(GZipDecoder().decodeBytes(gzipped));
    return decodeMusicInfo(json);
  } catch (_) {
    return null;
  }
}

/// Pulls a floc_music song out of arbitrary clipboard / chat text.
///
/// Scans [text] for the first embedded `flocmusic://song?...` link (so the
/// surrounding 口令 header — or any chat noise — is ignored) and decodes it.
/// Returns null when the text holds no recognizable floc link.
MusicInfo? extractSongLink(String text) {
  final match = _linkPattern.firstMatch(text);
  if (match == null) return null;
  return decodeSongLink(match.group(0)!);
}

/// True if [text] contains a floc_music song link — a cheap pre-check before
/// the heavier decode (e.g. to decide whether a clipboard read is worth acting
/// on at all).
bool containsSongLink(String text) => _linkPattern.hasMatch(text);

/// Restores the `=` padding stripped by [encodeSongLink] so [base64Url.decode]
/// accepts the value.
String _padBase64(String s) {
  final mod = s.length % 4;
  if (mod == 0) return s;
  return s + ('=' * (4 - mod));
}
