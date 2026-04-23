/// Parsed LRC line: timestamp + text (stripped of inline word tags).
class LrcLine {
  final Duration time;
  final String text;
  const LrcLine({required this.time, required this.text});

  @override
  bool operator ==(Object other) =>
      other is LrcLine && other.time == time && other.text == text;

  @override
  int get hashCode => Object.hash(time, text);

  @override
  String toString() => 'LrcLine($time, $text)';
}

/// Parse LRC text into an ordered list of timed lines.
///
/// Accepts the common LRC dialects we see from the five sources:
///   - `[mm:ss.ms]text`
///   - `[mm:ss.SS]text`  (two-digit centiseconds)
///   - `[mm:ss]text`
///   - `[mm:ss:ms]text`  (wy uses `:` as a decimal sep on some tracks)
///   - Multiple timestamps on one line: `[00:01.00][00:05.00]text` — yields
///     two LrcLines with the same text.
///
/// Header tags like `[ti:...]`, `[ar:...]`, `[offset:...]` are skipped.
/// Per-word timing tags (KRC `<0,300>...`) are stripped from the text.
///
/// Lines are returned in source order. Caller can sort by `.time` if a source
/// ever ships unsorted lyrics (kg and wy emit them in-order already).
List<LrcLine> parseLrc(String raw) {
  final out = <LrcLine>[];
  if (raw.isEmpty) return out;

  final source = raw.replaceAll('\r', '');
  final headerRe = RegExp(r'^\[(ti|ar|al|by|offset|language|id|kuwo):');
  final timeRe = RegExp(r'\[(\d{1,2}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
  final wordTagRe = RegExp(r'<\d+,\d+(?:,\d+)?>');

  for (final line in source.split('\n')) {
    if (line.trim().isEmpty) continue;
    if (headerRe.hasMatch(line)) continue;

    final matches = timeRe.allMatches(line).toList();
    if (matches.isEmpty) continue;
    final text = line
        .substring(matches.last.end)
        .replaceAll(wordTagRe, '')
        .trim();

    for (final m in matches) {
      final mm = int.tryParse(m.group(1)!) ?? 0;
      final ss = int.tryParse(m.group(2)!) ?? 0;
      final msRaw = m.group(3);
      var ms = 0;
      if (msRaw != null) {
        // Treat 2-digit as centiseconds, 3-digit as milliseconds (standard),
        // 1-digit as tenths of a second.
        final parsed = int.tryParse(msRaw) ?? 0;
        ms = switch (msRaw.length) {
          1 => parsed * 100,
          2 => parsed * 10,
          _ => parsed,
        };
      }
      out.add(
        LrcLine(
          time: Duration(minutes: mm, seconds: ss, milliseconds: ms),
          text: text,
        ),
      );
    }
  }

  return out;
}

/// Find the index of the LRC line that should be highlighted at [position].
///
/// Returns -1 when no line applies (e.g., before the first timestamp). The
/// list is assumed to be in ascending-time order — caller sorts if needed.
int currentLrcIndex(List<LrcLine> lines, Duration position) {
  if (lines.isEmpty) return -1;
  // Binary search for the last index whose time <= position.
  var lo = 0;
  var hi = lines.length - 1;
  var result = -1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (lines[mid].time <= position) {
      result = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  return result;
}
