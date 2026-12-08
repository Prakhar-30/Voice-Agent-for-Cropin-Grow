/// Cleans a raw speech transcript and turns spoken numbers into digits.
///
///   "nine eight four five zero one two three four five" -> "9845012345"
///   "double nine eight"                                 -> "998"
///   "ten point five acres"                              -> "10.5 acres"
///   "two and a half acres"                              -> "2.5 acres"
///   "one hundred and twenty"                            -> "120"
///   "ninety eight forty five"                           -> "9845"
class TextNormalizer {
  TextNormalizer._();

  static const _units = {
    'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
    'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
  };
  static const _teens = {
    'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14,
    'fifteen': 15, 'sixteen': 16, 'seventeen': 17, 'eighteen': 18,
    'nineteen': 19,
  };
  static const _tens = {
    'twenty': 20, 'thirty': 30, 'forty': 40, 'fourty': 40, 'fifty': 50,
    'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
  };
  static const _scales = {
    'thousand': 1000, 'lakh': 100000, 'lakhs': 100000, 'lac': 100000,
    'crore': 10000000,
  };

  /// Lower-cases, strips punctuation that STT engines insert and converts
  /// number words. Keeps characters meaningful to values: . / - @ % + :
  static String normalize(String input) {
    var t = input.toLowerCase();
    t = t.replaceAll(RegExp(r'[’`]'), "'");
    t = t.replaceAll(RegExp(r'[,;!?"()\[\]{}]'), ' ');
    // A full stop is only kept inside numbers / e-mails.
    t = t.replaceAllMapped(RegExp(r'\.(?!\d|[a-z]{2,}\b)'), (_) => ' ');
    t = t.replaceAll('%', ' percent ');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return _convertNumbers(t);
  }

  static bool _isNumberWord(String w) =>
      _units.containsKey(w) ||
      _teens.containsKey(w) ||
      _tens.containsKey(w) ||
      _scales.containsKey(w) ||
      w == 'hundred' ||
      w == 'double' ||
      w == 'triple' ||
      RegExp(r'^\d+(\.\d+)?$').hasMatch(w);

  static String _convertNumbers(String text) {
    final words = text.split(' ');
    final out = <String>[];
    var i = 0;
    while (i < words.length) {
      if (!_isNumberWord(words[i]) ||
          ((words[i] == 'double' || words[i] == 'triple') &&
              !(i + 1 < words.length && _isNumberWord(words[i + 1])))) {
        out.add(words[i]);
        i++;
        continue;
      }
      // Collect a run of number tokens (allowing 'and', 'point', 'oh', 'a half').
      final run = <String>[];
      while (i < words.length) {
        final w = words[i];
        if (_isNumberWord(w)) {
          run.add(w);
          i++;
        } else if ((w == 'oh' || w == 'o') && run.isNotEmpty &&
            i + 1 < words.length && _isNumberWord(words[i + 1])) {
          run.add('zero');
          i++;
        } else if (w == 'point' && run.isNotEmpty &&
            i + 1 < words.length && _isNumberWord(words[i + 1])) {
          run.add('point');
          i++;
        } else if (w == 'and' && run.isNotEmpty && i + 2 < words.length &&
            words[i + 1] == 'a' && words[i + 2] == 'half') {
          run.add('half');
          i += 3;
        } else if (w == 'and' && run.isNotEmpty &&
            (run.last == 'hundred' || _scales.containsKey(run.last)) &&
            i + 1 < words.length && _isNumberWord(words[i + 1])) {
          i++; // "one hundred and five"
        } else {
          break;
        }
      }
      out.add(_runToString(run));
    }
    return out.join(' ');
  }

  /// Converts a run of number tokens. Several independent values in one run
  /// (a phone number said in pairs or digit by digit) are concatenated, but
  /// numbers the recogniser already wrote as digits keep their spacing
  /// ("12 2026" stays a day and a year) and a spoken year ("twenty twenty
  /// six") stays a separate word.
  static String _runToString(List<String> run) {
    final values = <({String s, bool literal})>[];
    num total = 0;
    num current = 0;
    String? lastKind; // unit, teen, tens, hundred, scale, digits
    var has = false;
    var literal = false;
    String? decimals;
    var half = false;

    void flush() {
      if (!has) return;
      var v = total + current;
      var s = v.toInt().toString();
      if (decimals != null) s = '$s.$decimals';
      if (half) s = (v + 0.5).toString().replaceAll(RegExp(r'\.0$'), '');
      values.add((s: s, literal: literal));
      total = 0;
      current = 0;
      has = false;
      literal = false;
      lastKind = null;
      decimals = null;
      half = false;
    }

    var k = 0;
    while (k < run.length) {
      final w = run[k];
      if (w == 'point') {
        final buf = StringBuffer();
        k++;
        while (k < run.length && (_units.containsKey(run[k]) || RegExp(r'^\d+$').hasMatch(run[k]))) {
          buf.write(_units[run[k]] ?? run[k]);
          k++;
        }
        decimals = buf.toString();
        flush();
        continue;
      }
      if (w == 'half') {
        half = true;
        flush();
        k++;
        continue;
      }
      if (w == 'double' || w == 'triple') {
        flush();
        final n = k + 1 < run.length ? run[k + 1] : '';
        final d = _units[n]?.toString() ?? (RegExp(r'^\d$').hasMatch(n) ? n : null);
        if (d != null) {
          values.add((s: d * (w == 'double' ? 2 : 3), literal: false));
          k += 2;
        } else {
          k++;
        }
        continue;
      }
      if (_units.containsKey(w)) {
        final v = _units[w]!;
        if (has && (lastKind == 'tens' || lastKind == 'hundred' || lastKind == 'scale')) {
          current += v;
        } else {
          flush();
          current = v;
          has = true;
        }
        lastKind = 'unit';
      } else if (_teens.containsKey(w)) {
        if (has && (lastKind == 'hundred' || lastKind == 'scale')) {
          current += _teens[w]!;
        } else {
          flush();
          current = _teens[w]!;
          has = true;
        }
        lastKind = 'teen';
      } else if (_tens.containsKey(w)) {
        if (has && (lastKind == 'hundred' || lastKind == 'scale')) {
          current += _tens[w]!;
        } else {
          flush();
          current = _tens[w]!;
          has = true;
        }
        lastKind = 'tens';
      } else if (w == 'hundred') {
        if (!has) {
          current = 100;
          has = true;
        } else {
          current = (current == 0 ? 1 : current) * 100;
        }
        lastKind = 'hundred';
      } else if (_scales.containsKey(w)) {
        if (!has) {
          current = 1;
          has = true;
        }
        total += (current == 0 ? 1 : current) * _scales[w]!;
        current = 0;
        lastKind = 'scale';
      } else {
        // Literal digits written by the recogniser.
        if (w.contains('.') || (w.startsWith('0') && w.length > 1)) {
          flush();
          values.add((s: w, literal: true)); // keep leading zeros / decimals
        } else {
          final v = int.parse(w);
          if (has && w.length <= 2 &&
              ((lastKind == 'tens' && v < 10) || lastKind == 'hundred' || lastKind == 'scale')) {
            current += v;
            lastKind = 'unit';
          } else if (has && w.length >= 3 && lastKind == 'scale') {
            current += v;
            lastKind = 'digits';
          } else {
            flush();
            current = v;
            has = true;
            literal = true;
            lastKind = v < 10 ? 'unit' : v < 20 ? 'teen' : (v < 100 && v % 10 == 0) ? 'tens' : 'digits';
          }
        }
      }
      k++;
    }
    flush();

    final out = StringBuffer();
    for (var i = 0; i < values.length; i++) {
      final cur = values[i];
      final spokenYear = !cur.literal &&
          (cur.s == '19' || cur.s == '20') &&
          i + 1 < values.length &&
          RegExp(r'^\d{2}$').hasMatch(values[i + 1].s) &&
          values.length <= 4;
      if (i > 0 && ((cur.literal && values[i - 1].literal) || spokenYear)) out.write(' ');
      out.write(cur.s);
      if (spokenYear) {
        out.write(values[i + 1].s);
        i++;
        if (i + 1 < values.length) out.write(' ');
      }
    }
    return out.toString();
  }

  /// Title-cases a person/place name: "ramesh gowda" -> "Ramesh Gowda".
  static String titleCase(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  static String sentenceCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
