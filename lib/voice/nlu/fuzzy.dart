import 'dart:math';

/// Small, dependency-free fuzzy matcher tuned for spoken entity names
/// (farmers, plots, projects, alert types) where STT drifts by a letter
/// or splits/merges words ("bore well" vs "borewell").
class Fuzzy {
  Fuzzy._();

  static String clean(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[_\-/().,]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      prev = cur;
    }
    return prev[b.length];
  }

  static double ratio(String a, String b) {
    if (a.isEmpty && b.isEmpty) return 1;
    final d = levenshtein(a, b);
    return 1 - d / max(a.length, b.length);
  }

  /// Simplified Soundex so "Gopaal" ~ "Gopal", "Ramesh" ~ "Rames".
  static String soundex(String w) {
    if (w.isEmpty) return w;
    const codes = {
      'b': '1', 'f': '1', 'p': '1', 'v': '1',
      'c': '2', 'g': '2', 'j': '2', 'k': '2', 'q': '2', 's': '2', 'x': '2', 'z': '2',
      'd': '3', 't': '3', 'l': '4', 'm': '5', 'n': '5', 'r': '6',
    };
    final s = w.toLowerCase();
    final buf = StringBuffer(s[0]);
    var last = codes[s[0]] ?? '';
    for (var i = 1; i < s.length && buf.length < 4; i++) {
      final c = codes[s[i]] ?? '';
      if (c.isNotEmpty && c != last) buf.write(c);
      if (s[i] != 'h' && s[i] != 'w') last = c;
    }
    return buf.toString().padRight(4, '0');
  }

  static bool _tokenMatch(String a, String b) {
    if (a == b) return true;
    if (RegExp(r'\d').hasMatch(a) || RegExp(r'\d').hasMatch(b)) return false;
    if (a.length >= 4 && b.length >= 4 && ratio(a, b) >= 0.8) return true;
    return a.length >= 3 && b.length >= 3 && soundex(a) == soundex(b) && a[0] == b[0];
  }

  /// 0..1 similarity between a spoken query and a candidate label.
  static double score(String query, String candidate) {
    final q = clean(query);
    final c = clean(candidate);
    if (q.isEmpty || c.isEmpty) return 0;
    if (q == c) return 1;
    // Numbers are identifiers ("plot 4" is not "plot 3"): every number the
    // user said must be in the candidate.
    final qn = RegExp(r'\d+').allMatches(q).map((m) => m.group(0)).toSet();
    final cn = RegExp(r'\d+').allMatches(c).map((m) => m.group(0)).toSet();
    final numberPenalty = qn.isNotEmpty && !cn.containsAll(qn) ? 0.5 : 1.0;
    return (_score(q, c) * numberPenalty).clamp(0, 1).toDouble();
  }

  static double _score(String q, String c) {
    final qs = q.replaceAll(' ', '');
    final cs = c.replaceAll(' ', '');
    if (qs == cs) return 0.98;
    var best = ratio(qs, cs);

    final qt = q.split(' ');
    final ct = c.split(' ');
    var matched = 0;
    final used = <int>{};
    for (final t in qt) {
      for (var j = 0; j < ct.length; j++) {
        if (!used.contains(j) && _tokenMatch(t, ct[j])) {
          matched++;
          used.add(j);
          break;
        }
      }
    }
    if (matched > 0) {
      final tokenScore = matched / max(qt.length, ct.length);
      best = max(best, tokenScore);
      // Every spoken token found in the candidate ("begur plot 4" in
      // "begur plot 4/CA-1"): strong partial match.
      if (matched == qt.length) {
        best = max(best, 0.8 + 0.2 * (qt.length / ct.length));
      }
    }
    return best.clamp(0, 1).toDouble();
  }

  static List<MapEntry<T, double>> rank<T>(
      String query, Iterable<T> items, String Function(T) label) {
    final r = items.map((e) => MapEntry(e, score(query, label(e)))).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return r;
  }

  static MapEntry<T, double>? best<T>(
      String query, Iterable<T> items, String Function(T) label) {
    final r = rank(query, items, label);
    return r.isEmpty ? null : r.first;
  }
}
