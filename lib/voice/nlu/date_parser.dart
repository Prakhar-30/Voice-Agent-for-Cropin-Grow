/// Parses spoken dates into the app's DD/MM/YYYY format.
class SpokenDateParser {
  SpokenDateParser._();

  static const _months = {
    'january': 1, 'jan': 1, 'february': 2, 'feb': 2, 'march': 3, 'mar': 3,
    'april': 4, 'apr': 4, 'may': 5, 'june': 6, 'jun': 6, 'july': 7, 'jul': 7,
    'august': 8, 'aug': 8, 'september': 9, 'sept': 9, 'sep': 9, 'october': 10,
    'oct': 10, 'november': 11, 'nov': 11, 'december': 12, 'dec': 12,
  };
  static const _ordinals = {
    'first': 1, 'second': 2, 'third': 3, 'fourth': 4, 'fifth': 5, 'sixth': 6,
    'seventh': 7, 'eighth': 8, 'ninth': 9, 'tenth': 10, 'eleventh': 11,
    'twelfth': 12, 'thirteenth': 13, 'fourteenth': 14, 'fifteenth': 15,
    'sixteenth': 16, 'seventeenth': 17, 'eighteenth': 18, 'nineteenth': 19,
    'twentieth': 20, 'thirtieth': 30,
  };

  static String format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Returns the parsed date and how many leading words it used, or null.
  static ({DateTime date, int used})? parse(String text, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final t = text.toLowerCase().trim();
    final base = DateTime(today.year, today.month, today.day);

    final rel = <String, int>{
      'day before yesterday': -2, 'yesterday': -1, 'today': 0, 'tomorrow': 1,
    };
    for (final e in rel.entries) {
      if (t.startsWith(e.key)) {
        return (date: base.add(Duration(days: e.value)), used: e.key.split(' ').length);
      }
    }
    final ago = RegExp(r'^(\d+) (day|days|week|weeks|month|months) ago').firstMatch(t);
    if (ago != null) {
      final n = int.parse(ago.group(1)!);
      final unit = ago.group(2)!;
      final d = unit.startsWith('day')
          ? base.subtract(Duration(days: n))
          : unit.startsWith('week')
              ? base.subtract(Duration(days: 7 * n))
              : DateTime(base.year, base.month - n, base.day);
      return (date: d, used: ago.group(0)!.split(' ').length);
    }

    final numeric = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})').firstMatch(t);
    if (numeric != null) {
      var y = int.parse(numeric.group(3)!);
      if (y < 100) y += 2000;
      final d = _safe(y, int.parse(numeric.group(2)!), int.parse(numeric.group(1)!));
      if (d != null) return (date: d, used: 1);
    }

    // Token-based: "12th of march 2026", "march 12 2026", "twelfth march",
    // "20 first march" (normaliser output for "twenty first march").
    final words = t.split(' ');
    int? day;
    int? month;
    int? year;
    var used = 0;
    for (var i = 0; i < words.length && i < 6; i++) {
      var w = words[i].replaceAll(RegExp(r'(st|nd|rd|th)$'), '');
      if (w == 'of' || w == 'the' || w == 'on') {
        used = i + 1;
        continue;
      }
      if (_months.containsKey(words[i])) {
        if (month != null) break;
        month = _months[words[i]];
        used = i + 1;
        continue;
      }
      if (_ordinals.containsKey(words[i]) && day == null) {
        day = _ordinals[words[i]];
        used = i + 1;
        continue;
      }
      if (_ordinals.containsKey(words[i]) && day != null && day % 10 == 0 && day >= 20) {
        day = day + _ordinals[words[i]]!;
        used = i + 1;
        continue;
      }
      final n = int.tryParse(w);
      if (n == null) break;
      if (n >= 1000 && year == null && (day != null || month != null)) {
        year = n;
        used = i + 1;
        continue;
      }
      if (n >= 1 && n <= 31 && day == null) {
        day = n;
        used = i + 1;
        continue;
      }
      break;
    }
    if (day != null && month != null) {
      var y = year ?? today.year;
      final d = _safe(y, month, day);
      if (d != null) return (date: d, used: used);
    }
    return null;
  }

  static DateTime? _safe(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, m, d);
    return dt.month == m ? dt : null;
  }
}
