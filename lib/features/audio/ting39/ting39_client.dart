import 'dart:convert';

import 'package:dio/dio.dart';

/// Low-level HTTP client for ting39.com.
///
/// ting39 sits behind a "ptcms_guard" anti-bot wall: every fresh request is
/// answered with a tiny HTML page whose only job is to run an obfuscated JS
/// snippet that sets a `pt_guid` cookie and reloads. We replicate that in Dart:
///
///   1. GET the page.
///   2. If the body is the challenge (`var reversed = "..."`), reverse the
///      string, base64-decode it to recover the JS, pull out the `token`, and
///      stash a `pt_guid=<token>` + `ptcms_guard_retry=1` cookie.
///   3. Retry. The server also hands back a `pt_browser_id` cookie via
///      Set-Cookie which we persist like a browser would — deeper pages
///      (the full chapter directory) only clear once it's present.
///
/// One [Ting39Client] keeps a single cookie jar, so prime it with any page
/// (search / book) before hitting `/bookdir/...`.
class Ting39Client {
  Ting39Client({required Dio dio, this.baseUrl = 'https://www.ting39.com'})
    : _dio = dio;

  final Dio _dio;
  final String baseUrl;

  /// name → value cookie store, shared across every request from this client.
  final Map<String, String> _cookies = {};

  /// Desktop UA: the chapter-directory page only embeds the full episode list
  /// for a desktop client; a mobile UA truncates it to the latest few.
  static const String _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  /// Fetch [url], transparently solving the guard challenge. Returns the real
  /// page HTML. [referer] matters for the player iframe (it refuses to resolve
  /// without the originating episode page as referer).
  ///
  /// Throws [Ting39Exception] on HTTP failure or if the guard never clears.
  Future<String> getHtml(String url, {String? referer}) async {
    // Hard overall cap, checked between attempts. Without it a flaky guard or a
    // slow server could grind for minutes (6 retries × a 30s receive timeout =
    // up to 3 min PER call, and a page-load does two of them) — which is how
    // the player ended up "loading" for 10+ minutes. Past the deadline we bail
    // and let the caller surface a clear error instead of spinning.
    final sw = Stopwatch()..start();
    const deadline = Duration(seconds: 25);
    for (var attempt = 0; attempt < 6; attempt++) {
      if (sw.elapsed > deadline) break;
      final html = await _rawGet(url, referer: referer);
      final token = _extractGuardToken(html);
      if (token == null) return html; // real content
      _cookies['pt_guid'] = Uri.encodeComponent(token);
      _cookies['ptcms_guard_retry'] = '1';
    }
    throw const Ting39Exception('反爬验证未通过');
  }

  Future<String> _rawGet(String url, {String? referer}) async {
    final Response<String> resp;
    try {
      resp = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          // player.html legitimately takes ~10s server-side (anti-bot delay);
          // the shared dio's 15s receive timeout is too tight under any extra
          // slowness, so widen it just for ting39's HTML hops.
          receiveTimeout: const Duration(seconds: 30),
          headers: {
            'User-Agent': _ua,
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Referer': referer ?? '$baseUrl/',
            if (_cookies.isNotEmpty) 'Cookie': _cookieHeader(),
          },
        ),
      );
    } on DioException catch (e) {
      throw Ting39Exception('网络错误: ${e.message}');
    }
    _absorbSetCookie(resp);
    final code = resp.statusCode ?? 0;
    if (code >= 400) {
      throw Ting39Exception('HTTP $code', statusCode: code);
    }
    return resp.data ?? '';
  }

  String _cookieHeader() =>
      _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  /// Merge any Set-Cookie headers (notably `pt_browser_id`) into the jar.
  void _absorbSetCookie(Response resp) {
    final raw = resp.headers.map['set-cookie'];
    if (raw == null) return;
    for (final line in raw) {
      final first = line.split(';').first.trim();
      final eq = first.indexOf('=');
      if (eq <= 0) continue;
      final name = first.substring(0, eq).trim();
      final value = first.substring(eq + 1).trim();
      // Don't let the server's own empty guard cookies clobber ours.
      if (value.isEmpty) continue;
      _cookies[name] = value;
    }
  }

  /// Decode the guard challenge → the `token` value, or null if [html] isn't a
  /// challenge page. The challenge reverses a base64 string then evals it; we
  /// reverse + decode and regex out `var token = '...'`.
  static String? _extractGuardToken(String html) {
    final m = RegExp(r'var reversed = "([^"]+)"').firstMatch(html);
    if (m == null) return null;
    final reversed = m.group(1)!;
    final b64 = String.fromCharCodes(reversed.runes.toList().reversed);
    String code;
    try {
      code = utf8.decode(base64.decode(base64.normalize(b64)));
    } catch (_) {
      return null;
    }
    return RegExp(r"var token = '([^']+)'").firstMatch(code)?.group(1);
  }
}

class Ting39Exception implements Exception {
  final String message;
  final int? statusCode;
  const Ting39Exception(this.message, {this.statusCode});
  @override
  String toString() => 'Ting39Exception: $message';
}
