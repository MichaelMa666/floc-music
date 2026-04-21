/// Levenshtein-based similarity score in [0, 1], where 1 means identical.
///
/// Ported from lx-music-mobile/src/utils/common.ts:137-160.
/// Used by the search UI to rank cross-source results against the query.
double similar(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;

  // Ensure a.length <= b.length.
  if (a.length > b.length) {
    final t = a;
    a = b;
    b = t;
  }

  final mp = List<int>.generate(b.length + 1, (i) => i);

  for (var i = 1; i <= a.length; i++) {
    final ai = a.codeUnitAt(i - 1);
    var lt = mp[0];
    mp[0] = mp[0] + 1;
    for (var j = 1; j <= b.length; j++) {
      final bj = b.codeUnitAt(j - 1);
      final del = mp[j] + 1;
      final ins = mp[j - 1] + 1;
      final sub = lt + (ai == bj ? 0 : 1);
      var tmp = del;
      if (ins < tmp) tmp = ins;
      if (sub < tmp) tmp = sub;
      lt = mp[j];
      mp[j] = tmp;
    }
  }

  return 1 - (mp[b.length] / b.length);
}
